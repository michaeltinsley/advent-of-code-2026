from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_02.main import load_data, solve_part_1, solve_part_2


def test_part_01() raises:
    """Verify Part 1 against sample input."""
    var path = Path("src/day_02/test_input.txt")
    var expected_result = 16
    var data = load_data(path)
    var result = solve_part_1(data)
    assert_equal(result, expected_result)


def test_part_02() raises:
    """Verify Part 2 against the rearrangement example."""
    var path = Path("src/day_02/test_input_2.txt")
    var expected_result = 103
    var data = load_data(path)
    var result = solve_part_2(data)
    assert_equal(result, expected_result)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
