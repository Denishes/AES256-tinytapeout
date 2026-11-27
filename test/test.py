import cocotb
from cocotb.triggers import Timer
from preset_vectors import cases

VECTORS = list(cases())


class Driver:
    def __init__(self, d):
        self.d = d

    @property
    def status(self):
        return int(self.d.uio_out.value)

    async def step(self, cmd=0, data=0):
        self.d.clk.value = 0
        self.d.uio_in.value = cmd
        self.d.ui_in.value = data
        await Timer(50, units="ns")
        self.d.clk.value = 1
        await Timer(50, units="ns")

    async def reset(self):
        self.d.ena.value = 1
        self.d.rst_n.value = 0
        await self.step()
        await self.step()
        self.d.rst_n.value = 1
        assert self.status == 0
        assert int(self.d.uio_oe.value) == 0xf0

    async def load(self, index=0):
        for byte in VECTORS[index][0]:
            await self.step(1, byte)
        assert self.status & 0x20

    async def finish(self):
        for _ in range(32):
            if self.status & 0x40:
                return
            await self.step()
        assert False, "Completion timeout"

    async def read(self, index=0, pauses=False):
        for i, expected in enumerate(VECTORS[index][1]):
            if pauses:
                for _ in range(i % 3):
                    await self.step()
            assert self.status & 0x40
            assert int(self.d.uo_out.value) == expected, f"vector {index}, byte {i}"
            await self.step(4)
        assert not self.status & 0x40
        assert int(self.d.uo_out.value) == 0


@cocotb.test()
async def preset_keys_and_protocol(d):
    t = Driver(d)
    await t.reset()
    for index in range(len(VECTORS)):
        await t.load(index)
        assert t.status == 0x20
        await t.step(2)
        assert t.status == 0x10
        for _ in range(15):
            await t.step()
            assert t.status == 0x10, "VALID too early"
        await t.step()
        assert t.status == 0x40, "Expected VALID 16 periods after START"
        await t.read(index, pauses=False)
        assert t.status == 0


@cocotb.test()
async def command_errors_and_buffering(d):
    t = Driver(d)
    await t.reset()
    for cmd in [2, 4, 3, 5, 6, 7]:
        await t.step(cmd)
        assert t.status == 0x80
        await t.step(8)
        assert t.status == 0
    for bad_selector in [8, 255]:
        await t.step(1, bad_selector)
        assert t.status == 0x80
        await t.load()
        assert t.status == 0xa0, "Invalid selector must not advance count"
        await t.step(1, 255)
        assert t.status == 0xa0
        await t.step(2)
        assert t.status == 0x90
        # Invalid busy commands must neither corrupt inputs nor restart AES.
        for cmd in [1, 2, 4, 7]:
            await t.step(cmd, 255)
            assert t.status == 0x90
        await t.finish()
        assert t.status == 0xc0
        await t.read()
        await t.step(8)
        assert t.status == 0
    # Buffer the next complete request while retaining the unread result.
    await t.load(0)
    await t.step(2)
    await t.finish()
    first = int(d.uo_out.value)
    await t.load(1)
    assert t.status == 0x60
    assert int(d.uo_out.value) == first
    await t.read(0)
    assert t.status == 0x20
    await t.step(2)
    await t.finish()
    await t.read(1)
    assert t.status == 0
    # START explicitly replaces a previous unread result.
    await t.load(0)
    await t.step(2)
    await t.finish()
    await t.load(1)
    await t.step(2)
    assert t.status == 0x10
    await t.finish()
    await t.read(1)


@cocotb.test()
async def reset_abort_and_deselection(d):
    t = Driver(d)
    await t.reset()
    for mode in ["abort", "reset", "deselect"]:
        for phase in range(16):
            await t.load()
            await t.step(2)
            for _ in range(phase):
                await t.step()
            if mode == "abort":
                await t.step(15)  # ABORT overrides conflicting commands.
            else:
                if mode == "reset":
                    d.rst_n.value = 0
                else:
                    d.ena.value = 0
                await t.step()
                if mode == "deselect":
                    assert int(d.uio_oe.value) == 0
                d.rst_n.value = 1
                d.ena.value = 1
            assert t.status == 0
            assert int(d.uo_out.value) == 0
            for _ in range(18):
                await t.step()
                assert t.status == 0, "Stale completion after abort"
            await t.load()
            await t.step(2)
            await t.finish()
            await t.read()
    # Abort partially loaded input and partially read output.
    await t.step(1, 0)
    await t.step(1, 255)
    await t.step(8)
    assert t.status == 0
    await t.load()
    await t.step(2)
    await t.finish()
    await t.step(4)
    await t.step(8)
    assert t.status == 0
    assert int(d.uo_out.value) == 0
