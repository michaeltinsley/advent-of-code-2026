from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_07.main import load_data, solve_part_1


def test_part_01() raises:
    var data = load_data(Path("src/day_07/test_input.txt"))
    assert_equal(solve_part_1(data, Logger()), "10185,13797")


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
