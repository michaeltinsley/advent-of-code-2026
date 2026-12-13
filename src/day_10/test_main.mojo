from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_10.main import load_data, solve_part_1, solve_part_2


def test_part_01() raises:
    var path = Path("src/day_10/test_input.txt")
    var data = load_data(path)
    assert_equal(solve_part_1(data, Logger()), 48384)


def test_part_02() raises:
    var path = Path("src/day_10/test_input.txt")
    var data = load_data(path)
    assert_equal(solve_part_2(data, Logger()), 11424)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
