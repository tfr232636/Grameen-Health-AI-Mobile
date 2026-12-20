import logging

from django.conf import settings
from django.db import transaction

logger = logging.getLogger(__name__)


def run_shadow_prediction(
    case_type,
    patient,
    record,
    *,
    measurement_units=None,
):

    try:
        from .prediction_service import (
            predict_general,
            predict_maternal,
        )

        if case_type == "general":

            result = predict_general(
                patient,
                record,
                temperature_unit=getattr(
                    settings,
                    "ML_GENERAL_TEMPERATURE_UNIT",
                    None,
                ),
            )

        elif case_type == "maternal":

            result = predict_maternal(
                patient,
                record,
                measurement_units=(
                    measurement_units
                    if measurement_units is not None
                    else getattr(
                        settings,
                        "ML_MATERNAL_MEASUREMENT_UNITS",
                        None,
                    )
                ),
            )

        else:
            return None

        logger.info(
            "ML_SHADOW case=%s status=%s",
            case_type,
            result.get("status"),
        )

        return result

    except Exception:

        logger.warning(
            "ML_SHADOW unavailable: %s",
            case_type,
        )

        return None


def schedule_shadow_prediction(
    case_type,
    patient,
    record,
    *,
    measurement_units=None,
):

    if not getattr(
        settings,
        "ML_SHADOW_ENABLED",
        False,
    ):
        return

    if measurement_units is None:

        callback = lambda: run_shadow_prediction(
            case_type,
            patient,
            record,
        )

    else:

        units = dict(measurement_units)

        callback = lambda: run_shadow_prediction(
            case_type,
            patient,
            record,
            measurement_units=units,
        )

    transaction.on_commit(
        callback,
        robust=True,
    )

