from std.pathlib import Path
from std.logger import Logger
from std.testing import TestSuite, assert_equal

from day_03.main import load_data, solve_part_1


def make_test_logger() -> Logger[]:
    return Logger()


def test_part_01() raises:
    """Verify Part 1 against sample input."""
    var path = Path("src/day_03/test_input.txt")
    var expected_result = 30
    var data = load_data(path)
    var logger = make_test_logger()
    var result = solve_part_1(data, logger)
    assert_equal(result, expected_result)


# def test_part_02() raises:
#     """Verify Part 2 against the rearrangement example."""
#     var path = Path("src/day_02/test_input_2.txt")
#     var expected_result = 103
#     var data = load_data(path)
#     var result = solve_part_2(data)
#     assert_equal(result, expected_result)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
