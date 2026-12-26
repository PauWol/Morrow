"""Small standard-library bootstrap so startup failures are never silent."""

from __future__ import annotations

import logging


def main() -> int:
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(name)s: %(message)s",
    )
    try:
        # Import Qt only inside the guard: missing/broken PySide6 installations
        # should produce a useful traceback in the desktop launcher's log.
        from .main import main as application_main

        return int(application_main())
    except KeyboardInterrupt:
        logging.getLogger("morrow").info("Morrow interrupted by user")
        return 130
    except BaseException:
        logging.getLogger("morrow").exception("Morrow failed during startup or execution")
        return 1
