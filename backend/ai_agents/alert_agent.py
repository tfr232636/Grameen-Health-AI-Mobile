from apps.alerts.models import Alert


# ============================================================
# CHW RECEIVER RESOLVER
# ============================================================

def resolve_chw_receiver(patient):
    """
    Find the authorized CHW responsible for a patient.

    Priority:
    1. Explicitly assigned CHW
    2. Original CHW creator (legacy patients only)

    Self-registered patients without a CHW assignment
    remain unassigned.

    Never automatically assign an arbitrary CHW.
    """

    # Priority 1: Explicit CHW assignment
    assigned_chw = patient.assigned_chw

    if assigned_chw is not None:

        if (
            assigned_chw.role == "chw"
            and assigned_chw.is_active
            and assigned_chw.status == "active"
        ):
            return assigned_chw

        # Do not fall back to another CHW when
        # an explicit assignment exists but is invalid.
        return None

    # Priority 2: Legacy CHW-created patient
    creator = patient.created_by

    if creator is not None:

        if (
            creator.role == "chw"
            and creator.is_active
            and creator.status == "active"
        ):
            return creator

    # No authorized CHW found
    return None


# ============================================================
# GENERAL TRIAGE ALERT AGENT
# ============================================================

def create_general_alerts(
    *,
    patient,
    risk_result,
    requesting_user=None,
):
    """
    General triage alert rules:

    Low Risk:
        No alert

    Moderate Risk:
        No alert in the current general workflow

    High Risk:
        CHW alert

    Emergency:
        Doctor alert + CHW alert

    CHW receiver is resolved from the patient
    assignment, not simply the requesting user.
    """

    alerts = []

    risk_level = risk_result.risk_level

    chw_receiver = resolve_chw_receiver(patient)

    # --------------------------------------------------------
    # LOW RISK
    # --------------------------------------------------------

    if risk_level == "Low Risk":
        return alerts

    # --------------------------------------------------------
    # MODERATE RISK
    # --------------------------------------------------------

    if risk_level == "Moderate Risk":
        return alerts

    # --------------------------------------------------------
    # HIGH RISK
    # --------------------------------------------------------

    if risk_level == "High Risk":

        chw_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="chw",
            receiver=chw_receiver,
            alert_type="General High Risk",
            message=(
                f"High-risk general case: "
                f"{patient.name}. "
                f"Doctor consultation referral created."
            ),
        )

        alerts.append(chw_alert)

    # --------------------------------------------------------
    # EMERGENCY
    # --------------------------------------------------------

    elif risk_level == "Emergency":

        # Doctor alert
        doctor_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="doctor",
            receiver=None,
            alert_type="General Emergency",
            message=(
                f"Emergency general case: "
                f"{patient.name}. "
                f"Immediate hospital referral recommended."
            ),
        )

        alerts.append(doctor_alert)

        # CHW alert
        chw_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="chw",
            receiver=chw_receiver,
            alert_type="General Emergency",
            message=(
                f"Emergency patient: "
                f"{patient.name}. "
                f"Immediate referral required."
            ),
        )

        alerts.append(chw_alert)

    # Always return a list
    return alerts


# ============================================================
# MATERNAL TRIAGE ALERT AGENT
# ============================================================

def create_maternal_alerts(
    *,
    patient,
    risk_result,
    requesting_user=None,
):
    """
    Maternal triage alert rules:

    Low Risk:
        No alert

    Moderate Risk:
        CHW follow-up alert

    High Risk:
        CHW high-risk alert
        Doctor consultation referral is handled
        by the Referral Agent

    Emergency:
        Doctor alert + CHW alert

    CHW receiver is resolved through the patient's
    explicit assignment or legacy creator relationship.
    """

    alerts = []

    risk_level = risk_result.risk_level

    chw_receiver = resolve_chw_receiver(patient)

    # --------------------------------------------------------
    # LOW RISK
    # --------------------------------------------------------

    if risk_level == "Low Risk":
        return alerts

    # --------------------------------------------------------
    # MODERATE RISK
    # --------------------------------------------------------

    if risk_level == "Moderate Risk":

        chw_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="chw",
            receiver=chw_receiver,
            alert_type="Maternal Follow-up",
            message=(
                f"Maternal follow-up required for "
                f"{patient.name}."
            ),
        )

        alerts.append(chw_alert)

    # --------------------------------------------------------
    # HIGH RISK
    # --------------------------------------------------------

    elif risk_level == "High Risk":

        chw_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="chw",
            receiver=chw_receiver,
            alert_type="Maternal High Risk",
            message=(
                f"High-risk maternal case: "
                f"{patient.name}. "
                f"Doctor consultation referral created."
            ),
        )

        alerts.append(chw_alert)

    # --------------------------------------------------------
    # EMERGENCY
    # --------------------------------------------------------

    elif risk_level == "Emergency":

        # Doctor emergency alert
        doctor_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="doctor",
            receiver=None,
            alert_type="Maternal Emergency",
            message=(
                f"Emergency maternal case: "
                f"{patient.name}. "
                f"Immediate hospital referral required."
            ),
        )

        alerts.append(doctor_alert)

        # CHW emergency alert
        chw_alert = Alert.objects.create(
            patient=patient,
            risk_result=risk_result,
            receiver_role="chw",
            receiver=chw_receiver,
            alert_type="Maternal Emergency",
            message=(
                f"Emergency maternal patient: "
                f"{patient.name}. "
                f"Immediate referral required."
            ),
        )

        alerts.append(chw_alert)

    # Always return a list
    return alerts