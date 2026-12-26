import re

import my_package


def test_version_is_exposed() -> None:
    assert re.match(r"\d+\.\d+\.\d+", my_package.__version__)
