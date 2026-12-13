from std.logger import Logger
from std.pathlib import Path
from std.testing import TestSuite, assert_equal

from day_08.main import load_data, solve_part_1, solve_part_2


def test_part_01() raises:
    var data = load_data(Path("src/day_08/test_input.txt"))
    assert_equal(solve_part_1(data, Logger()), "dceacbed")


def test_part_02() raises:
    var data = load_data(Path("src/day_08/test_input.txt"))
    assert_equal(solve_part_2(data, Logger()), "edebcaac")


def main() raises:
    """Run all discovered tests in this module."""
    TestSuite.discover_tests[__functions_in_module()]().run()
