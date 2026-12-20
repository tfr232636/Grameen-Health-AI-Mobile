from apps.referrals.models import Referral
from ai_agents.alert_agent import resolve_chw_receiver


def create_referral(
    *,
    patient,
    risk_result,
    requesting_user=None,
):
    """
    Creates a referral based on final risk level.

    Low Risk:
        No referral

    Moderate Risk:
        CHW Follow-up

    High Risk:
        Doctor Consultation

    Emergency:
        Emergency Referral
    """

    risk_level = risk_result.risk_level

    if risk_level == "Low Risk":
        return None

    chw_user = resolve_chw_receiver(patient)

    if risk_level == "Moderate Risk":
        referral_type = "CHW Follow-up"

    elif risk_level == "High Risk":
        referral_type = "Doctor Consultation"

    elif risk_level == "Emergency":
        referral_type = "Emergency Referral"

    else:
        return None

    referral = Referral.objects.create(
        patient=patient,
        risk_result=risk_result,
        doctor=None,
        chw=chw_user,
        referral_type=referral_type,
        reason=risk_result.main_reasons,
        status="pending",
    )

    return referral