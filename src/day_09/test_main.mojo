from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_09.main import load_data, solve_part_1, solve_part_2


def make_test_logger() -> Logger[]:
    return Logger()


def test_part_01() raises:
    var path = Path("src/day_09/test_input.txt")
    var data = load_data(path)
    var logger = make_test_logger()
    var result = solve_part_1(data, logger)
    assert_equal(result, 1853455)


def test_part_02() raises:
    var path = Path("src/day_09/test_input.txt")
    var data = load_data(path)
    var logger = make_test_logger()
    var result = solve_part_2(data, logger)
    assert_equal(result, 2663193)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
