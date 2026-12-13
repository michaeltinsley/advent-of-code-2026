from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_10.main import load_data, min_region_instructions, solve_part_1


def test_part_01() raises:
    var path = Path("src/day_10/test_input.txt")
    var data = load_data(path)
    assert_equal(solve_part_1(data, Logger()), 48384)


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
