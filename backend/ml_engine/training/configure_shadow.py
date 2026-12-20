import os
import ast
import importlib
import shutil
from pathlib import Path

import django

django.setup()

module_name = os.environ["DJANGO_SETTINGS_MODULE"]

module = importlib.import_module(module_name)

path = Path(module.__file__)

source = path.read_text(encoding="utf-8-sig")

marker = "# ML SHADOW CONFIGURATION V1"

if marker in source:
    raise RuntimeError(
        "ML configuration already exists."
    )

configuration = """

# ML SHADOW CONFIGURATION V1

# Experimental local research only.
ML_SHADOW_ENABLED = DEBUG

# General assessment temperature contract.
ML_GENERAL_TEMPERATURE_UNIT = "Fahrenheit"

# Maternal units are not yet verified.
ML_MATERNAL_MEASUREMENT_UNITS = None

# Enable research logging without patient identifiers.
LOGGING = globals().get("LOGGING", {
    "version": 1,
    "disable_existing_loggers": False,
})

LOGGING.setdefault("handlers", {})["ml_shadow_console"] = {
    "class": "logging.StreamHandler",
}

LOGGING.setdefault("loggers", {})[
    "ml_engine.services.shadow_service"
] = {
    "handlers": ["ml_shadow_console"],
    "level": "INFO",
    "propagate": False,
}
"""

updated = source + configuration

ast.parse(updated)

backup = path.with_name(
    path.name + ".pre_ml_shadow.bak"
)

if backup.exists():
    raise RuntimeError(
        "Settings backup already exists."
    )

shutil.copy2(path, backup)

path.write_text(
    updated,
    encoding="utf-8",
)

print("Settings File:", path)
print("Backup:", backup)
print("PASS: ML Shadow Configuration Added")

