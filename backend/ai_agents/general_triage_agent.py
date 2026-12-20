def calculate_general_risk(patient, symptom):
    score = 0
    reasons = []

    # =====================================
    # Fever
    # =====================================
    if symptom.fever == "yes":
        score += 10
        reasons.append("Fever")

    # =====================================
    # Cough
    # =====================================
    if symptom.cough == "yes":
        score += 5
        reasons.append("Cough")

    # =====================================
    # Duration
    # =====================================
    if 3 <= symptom.duration_days <= 5:
        score += 10
        reasons.append("Symptoms lasting 3-5 days")

    elif symptom.duration_days > 5:
        score += 20
        reasons.append("Symptoms lasting more than 5 days")

    # =====================================
    # Temperature
    # =====================================
    if (
        symptom.temperature is not None
        and symptom.temperature >= 103
    ):
        score += 20
        reasons.append("High fever (103°F or above)")

    # =====================================
    # Breathing Problem
    # =====================================
    if symptom.breathing_problem == "yes":
        score += 25
        reasons.append("Breathing problem")

    # =====================================
    # Chest Pain
    # =====================================
    if symptom.chest_pain == "yes":
        score += 25
        reasons.append("Chest pain")

    # =====================================
    # Diarrhea
    # =====================================
    if symptom.diarrhea == "yes":
        score += 10
        reasons.append("Diarrhea")

    # =====================================
    # Vomiting
    # =====================================
    if symptom.vomiting == "yes":
        score += 10
        reasons.append("Vomiting")

    # =====================================
    # Weakness
    # =====================================
    if symptom.weakness == "yes":
        score += 15
        reasons.append("Weakness")

    # =====================================
    # Age
    # =====================================
    if patient.age > 50:
        score += 10
        reasons.append("Age above 50")

    # =====================================
    # Comorbidity - FIXED
    # =====================================
    raw_comorbidity = symptom.comorbidity

    comorbidity = (
        str(raw_comorbidity).strip()
        if raw_comorbidity is not None
        else ""
    )

    no_comorbidity_values = {
        "",
        "none",
        "no",
        "null",
        "n/a",
        "na",
        "not applicable",
        "no comorbidity",
        "no known comorbidity",
        "no known comorbidities",
    }

    if comorbidity.casefold() not in no_comorbidity_values:
        score += 15
        reasons.append(
            f"Comorbidity: {comorbidity}"
        )

    # =====================================
    # Deterministic Emergency Override
    # =====================================
    emergency_override = False

    if (
        symptom.chest_pain == "yes"
        and symptom.breathing_problem == "yes"
    ):
        emergency_override = True
        reasons.append(
            "Emergency override: chest pain with breathing problem"
        )

    # =====================================
    # Risk Classification
    # =====================================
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

    # =====================================
    # Recommendation
    # =====================================
    if risk_level == "Low Risk":
        recommendation = (
            "Home monitoring, rest, fluid intake, "
            "and follow-up if symptoms continue."
        )

    elif risk_level == "Moderate Risk":
        recommendation = (
            "Community Health Worker follow-up recommended."
        )

    elif risk_level == "High Risk":
        recommendation = (
            "Doctor consultation recommended within 24-48 hours."
        )

    else:
        recommendation = (
            "Immediate hospital referral."
        )

    # =====================================
    # Return Final Result
    # =====================================
    return {
        "risk_score": score,
        "risk_level": risk_level,
        "main_reasons": reasons,
        "recommendation": recommendation,
        "emergency_override": emergency_override,
    }