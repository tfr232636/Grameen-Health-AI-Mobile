def calculate_maternal_risk(patient, maternal):
    """
    Grameen Health AI - MVP Maternal Risk Engine

    Canonical implementation basis:
    - Maternal Risk Workflow scoring table
    - Emergency override rules

    Note:
    The source document contains some scoring/demo-case
    inconsistencies. This implementation follows the explicit
    scoring table and emergency override rules.

    Blood sugar is stored but not scored because the source
    document does not define a numeric "high" threshold.
    """

    score = 0
    reasons = []

    # -----------------------------------
    # Helper
    # -----------------------------------

    danger_sign_present = any([
        maternal.bleeding == "yes",
        maternal.swelling == "yes",
        maternal.severe_headache == "yes",
        maternal.reduced_fetal_movement == "yes",
    ])

    # -----------------------------------
    # Age
    # -----------------------------------

    if patient.age < 18:
        score += 15
        reasons.append("Maternal age below 18")

    elif patient.age > 35:
        score += 15
        reasons.append("Maternal age above 35")

    # -----------------------------------
    # Pregnancy week + danger sign
    # -----------------------------------

    if danger_sign_present:
        if maternal.pregnancy_week < 12:
            score += 10
            reasons.append(
                "Danger sign present during early pregnancy"
            )

        elif maternal.pregnancy_week > 28:
            score += 15
            reasons.append(
                "Danger sign present after 28 weeks of pregnancy"
            )

    # -----------------------------------
    # Blood pressure
    # -----------------------------------

    if (
        maternal.systolic_bp >= 140
        or maternal.diastolic_bp >= 90
    ):
        score += 25
        reasons.append("High blood pressure")

    # -----------------------------------
    # Hemoglobin
    # -----------------------------------

    if maternal.hemoglobin < 8:
        score += 25
        reasons.append("Hemoglobin below 8")

    elif 8 <= maternal.hemoglobin <= 10:
        score += 15
        reasons.append("Low hemoglobin")

    # -----------------------------------
    # Swelling + severe headache
    # -----------------------------------
    # Combination rule is used instead of
    # double-counting both individual rules.

    if (
        maternal.swelling == "yes"
        and maternal.severe_headache == "yes"
    ):
        score += 25
        reasons.append(
            "Severe headache with swelling"
        )

    else:
        if maternal.swelling == "yes":
            score += 15
            reasons.append("Swelling")

        if maternal.severe_headache == "yes":
            score += 15
            reasons.append("Severe headache")

    # -----------------------------------
    # Reduced fetal movement
    # -----------------------------------

    if maternal.reduced_fetal_movement == "yes":
        score += 30
        reasons.append("Reduced fetal movement")

    # -----------------------------------
    # Previous pregnancy history
    # -----------------------------------

    if maternal.previous_miscarriage == "yes":
        score += 10
        reasons.append("Previous miscarriage")

    if maternal.previous_c_section == "yes":
        score += 10
        reasons.append("Previous C-section")

    if maternal.previous_complication == "yes":
        score += 15
        reasons.append(
            "Previous pregnancy complication"
        )

    # -----------------------------------
    # ANC visits
    # -----------------------------------

    if maternal.anc_visit_count < 2:
        score += 10
        reasons.append("Low ANC visit count")

    # -----------------------------------
    # Emergency override
    # -----------------------------------

    emergency_override = False
    emergency_reasons = []

    if maternal.bleeding == "yes":
        emergency_override = True
        emergency_reasons.append(
            "Bleeding during pregnancy"
        )

    if (
        maternal.systolic_bp >= 160
        or maternal.diastolic_bp >= 110
    ):
        emergency_override = True
        emergency_reasons.append(
            "Severely high blood pressure"
        )

    if (
        maternal.reduced_fetal_movement == "yes"
        and maternal.severe_headache == "yes"
        and maternal.swelling == "yes"
    ):
        emergency_override = True
        emergency_reasons.append(
            "Reduced fetal movement with severe headache and swelling"
        )

    reasons.extend(
        [
            f"Emergency override: {reason}"
            for reason in emergency_reasons
        ]
    )

    # -----------------------------------
    # Final risk level
    # -----------------------------------

    if emergency_override:
        risk_level = "Emergency"

    elif score <= 20:
        risk_level = "Low Risk"

    elif score <= 45:
        risk_level = "Moderate Risk"

    elif score <= 70:
        risk_level = "High Risk"

    else:
        risk_level = "Emergency"
    
    raw_score = score
    # User-facing score is normalized to a maximum of 100.
    risk_score = min(raw_score, 100)    

    # -----------------------------------
    # Recommendation
    # -----------------------------------

    if risk_level == "Low Risk":
        recommendation = (
            "Continue regular ANC checkup "
            "and routine monitoring."
        )

    elif risk_level == "Moderate Risk":
        recommendation = (
            "CHW follow-up recommended "
            "and regular ANC checkup needed."
        )

    elif risk_level == "High Risk":
        recommendation = (
            "Doctor consultation recommended "
            "within 24 hours."
        )

    else:
        recommendation = (
            "Immediate hospital referral."
        )

    return {
        "raw_score": raw_score,
        "risk_score": risk_score,
        "risk_level": risk_level,
        "main_reasons": reasons,
        "recommendation": recommendation,
        "emergency_override": emergency_override,
    }