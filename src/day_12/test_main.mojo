from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_12.main import load_data, solve_part_1


def test_part_01() raises:
    var path = Path("src/day_12/test_input.txt")
    var data = load_data(path)
    assert_equal(solve_part_1(data, Logger()), 19472200)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
