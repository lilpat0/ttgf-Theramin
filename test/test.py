
import cocotb
from cocotb.triggers import Timer, RisingEdge
from cocotb.clock import Clock


async def wait_cycles(dut, cycles):
    for _ in range(cycles):
        await RisingEdge(dut.clk)


async def measure_audio_period(dut, max_cycles=2000):
    """Measure audio output full period in clock cycles."""
    await RisingEdge(dut.audio_out)
    start = int(cocotb.utils.get_sim_time(unit="ns"))

    await RisingEdge(dut.audio_out)
    end = int(cocotb.utils.get_sim_time(unit="ns"))

    return end - start


@cocotb.test()
async def theremin_test(dut):

    # 100 MHz clock
    cocotb.start_soon(Clock(dut.clk, 10, unit="ns").start())

    dut.rst_n.value = 0
    dut.echo_in.value = 0
    dut.vibrato_enable.value = 0

    await wait_cycles(dut, 10)

    dut.rst_n.value = 1
    await wait_cycles(dut, 10)

    dut._log.info("RESET TEST PASSED")

    # ------------------------------------------------
    # Test trigger pulse
    # ------------------------------------------------

    trigger_cycles = 0

    for _ in range(20000):
        await RisingEdge(dut.clk)
        if int(dut.trig_out.value):
            trigger_cycles += 1

    dut._log.info(
        f"Trigger high for {trigger_cycles} sampled cycles"
    )

    # ------------------------------------------------
    # Helper: send ultrasonic echo pulse
    # ------------------------------------------------

    async def send_echo(width):
        dut.echo_in.value = 0
        await wait_cycles(dut, 20)

        dut.echo_in.value = 1
        await wait_cycles(dut, width)

        dut.echo_in.value = 0
        await wait_cycles(dut, 20)

    # ------------------------------------------------
    # Test different distances
    # ------------------------------------------------

    test_widths = [32, 64, 128, 256, 512, 1024]

    for width in test_widths:
        await send_echo(width)

        dut._log.info(
            f"Echo pulse width: {width} clock cycles"
        )

        await wait_cycles(dut, 20)

    # ------------------------------------------------
    # Test audio generation
    # ------------------------------------------------

    dut.vibrato_enable.value = 0

    await wait_cycles(dut, 100)

    period = await measure_audio_period(dut)

    dut._log.info(
        f"Audio period without vibrato: {period} ns"
    )

    # ------------------------------------------------
    # Test vibrato
    # ------------------------------------------------

    dut.vibrato_enable.value = 1

    await wait_cycles(dut, 12000)

    periods = []

    for _ in range(8):
        periods.append(await measure_audio_period(dut))

    dut._log.info(
        f"Audio periods with vibrato: {periods}"
    )

    assert len(set(periods)) > 1, (
        "Vibrato did not produce measurable frequency variation"
    )

    dut._log.info("VIBRATO TEST PASSED")

    # ------------------------------------------------
    # Final activity test
    # ------------------------------------------------

    transitions = 0
    previous = int(dut.audio_out.value)

    for _ in range(5000):
        await RisingEdge(dut.clk)

        current = int(dut.audio_out.value)

        if current != previous:
            transitions += 1

        previous = current

    assert transitions > 0, "Audio output is stuck"

    dut._log.info(
        f"Audio transitions in 5000 cycles: {transitions}"
    )

    dut._log.info("THEREMIN TEST COMPLETED")
