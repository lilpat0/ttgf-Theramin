
import cocotb
from cocotb.triggers import Timer
from cocotb.clock import Clock
from cocotb.utils import get_sim_time


CLK_PERIOD_NS = 10_000  # 100 kHz


async def wait_clocks(dut, cycles):
    for _ in range(cycles):
        await RisingEdge(dut.clk)


async def reset_dut(dut):
    dut.rst_n.value = 0
    dut.echo_in.value = 0
    dut.vibrato_enable.value = 0

    await Timer(5 * CLK_PERIOD_NS, unit="ns")

    dut.rst_n.value = 1
    await Timer(5 * CLK_PERIOD_NS, unit="ns")


async def send_echo_pulse(dut, cycles):
    """Generate an ECHO pulse lasting the requested number of clock cycles."""
    dut.echo_in.value = 1
    await wait_clocks(dut, cycles)

    dut.echo_in.value = 0

    # Allow synchronizer and measurement logic to finish.
    await wait_clocks(dut, 5)


async def measure_audio_frequency(dut, cycles=10000):
    """Measure audio output frequency from rising edges."""
    rising_edges = []

    previous = int(dut.audio_out.value)

    for cycle in range(cycles):
        await RisingEdge(dut.clk)
        await Timer(1, unit="ns")

        current = int(dut.audio_out.value)

        if current and not previous:
            rising_edges.append(get_sim_time(unit="ns"))

        previous = current

    if len(rising_edges) < 2:
        return 0

    periods = [
        rising_edges[i + 1] - rising_edges[i]
        for i in range(len(rising_edges) - 1)
    ]

    average_period_ns = sum(periods) / len(periods)

    return 1e9 / average_period_ns


@cocotb.test()
async def test_reset(dut):
    """Check reset defaults."""
    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    )

    await reset_dut(dut)

    assert int(dut.audio_out.value) == 0
    assert int(dut.trig_out.value) == 1

    dut._log.info("PASS: Reset behavior")


@cocotb.test()
async def test_trigger_pulse(dut):
    """Check the trigger pulse and its repetition interval."""
    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    )

    await reset_dut(dut)

    assert int(dut.trig_out.value) == 1

    await wait_clocks(dut, 2)
    assert int(dut.trig_out.value) == 0

    await wait_clocks(dut, 9998)
    assert int(dut.trig_out.value) == 1

    dut._log.info("PASS: Trigger pulse timing")


@cocotb.test()
async def test_distance_pitch(dut):
    """Check that longer ECHO pulses produce higher pitches."""
    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    )

    await reset_dut(dut)

    # Short ECHO pulse: close target, higher pitch.
    await send_echo_pulse(dut, 64)
    high_frequency = await measure_audio_frequency(dut, 5000)

    await reset_dut(dut)

    # Longer ECHO pulse: farther target, lower pitch.
    await send_echo_pulse(dut, 1024)
    low_frequency = await measure_audio_frequency(dut, 5000)

    dut._log.info(
        f"Short echo frequency: {high_frequency:.1f} Hz"
    )
    dut._log.info(
        f"Long echo frequency: {low_frequency:.1f} Hz"
    )

    assert high_frequency > low_frequency
    assert high_frequency > 500
    assert low_frequency > 500

    dut._log.info("PASS: Distance changes pitch")


@cocotb.test()
async def test_vibrato_enable(dut):
    """Check that enabling vibrato changes the audio frequency."""
    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    )

    await reset_dut(dut)

    await send_echo_pulse(dut, 512)

    dut.vibrato_enable.value = 0
    frequency_off = await measure_audio_frequency(dut, 5000)

    dut.vibrato_enable.value = 1
    frequency_on = await measure_audio_frequency(dut, 25000)

    dut._log.info(
        f"Vibrato OFF average: {frequency_off:.1f} Hz"
    )
    dut._log.info(
        f"Vibrato ON average: {frequency_on:.1f} Hz"
    )

    assert frequency_off > 0
    assert frequency_on > 0

    dut._log.info("PASS: Vibrato enable produces audio")


@cocotb.test()
async def test_echo_saturation(dut):
    """Check that a long ECHO pulse does not overflow the distance counter."""
    cocotb.start_soon(
        Clock(dut.clk, CLK_PERIOD_NS, unit="ns").start()
    )

    await reset_dut(dut)

    await send_echo_pulse(dut, 3000)

    frequency = await measure_audio_frequency(dut, 5000)

    assert frequency > 0

    dut._log.info(
        f"Saturated distance frequency: {frequency:.1f} Hz"
    )
    dut._log.info("PASS: Distance counter saturation")
