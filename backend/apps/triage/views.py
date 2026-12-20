from django.db import transaction

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from ai_agents.alert_agent import create_general_alerts
from ai_agents.general_triage_agent import calculate_general_risk
from ai_agents.referral_agent import create_referral

from apps.risk.models import RiskResult

from ml_engine.services.shadow_service import schedule_shadow_prediction

from .serializers import GeneralTriageSerializer


class GeneralTriageView(APIView):

    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request):

        user = request.user

        # =========================================
        # Role Access
        # =========================================

        if (
            not user.is_active
            or user.status != "active"
            or user.role not in [
                "patient",
                "chw",
                "admin",
            ]
        ):
            return Response(
                {
                    "detail": (
                        "You do not have permission "
                        "to submit general triage data."
                    )
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # =========================================
        # Validate Input
        # =========================================

        serializer = GeneralTriageSerializer(
            data=request.data
        )

        serializer.is_valid(
            raise_exception=True
        )

        patient = serializer.validated_data[
            "patient"
        ]

        # =========================================
        # Data-Level Access Control
        # =========================================

        if user.role == "patient":

            if patient.user_id != user.id:

                return Response(
                    {
                        "detail": (
                            "You can submit data only "
                            "for your own patient profile."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        elif user.role == "chw":

            # Explicit CHW assignment
            is_assigned_chw = (
                patient.assigned_chw_id == user.id
            )

            # Legacy CHW-created patients
            # Only when no explicit assignment exists
            is_legacy_creator = (
                patient.assigned_chw_id is None
                and patient.created_by_id == user.id
            )

            if not (
                is_assigned_chw
                or is_legacy_creator
            ):

                return Response(
                    {
                        "detail": (
                            "You are not authorized "
                            "to submit an assessment "
                            "for this patient."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        # Admin access is permitted by role check.

        # =========================================
        # Save Symptom Record
        # =========================================

        symptom_record = serializer.save()

        # =========================================
        # General Risk Engine
        # =========================================

        risk_data = calculate_general_risk(
            patient,
            symptom_record,
        )

        # =========================================
        # Save Risk Result
        # =========================================

        risk_result = RiskResult.objects.create(
            patient=patient,
            case_type="general",
            source_record_id=symptom_record.id,
            risk_score=risk_data["risk_score"],
            risk_level=risk_data["risk_level"],
            main_reasons="\n".join(
                risk_data["main_reasons"]
            ),
            recommendation=risk_data[
                "recommendation"
            ],
            model_name="Rule-Based MVP Engine",
        )

        # =========================================
        # Referral Agent
        # =========================================

        referral = create_referral(
            patient=patient,
            risk_result=risk_result,
            requesting_user=user,
        )

        # =========================================
        # Alert Agent
        # =========================================

        alerts = create_general_alerts(
            patient=patient,
            risk_result=risk_result,
            requesting_user=user,
        ) or []

        # Experimental ML shadow prediction.
        # Existing rule-based decisions remain unchanged.
        schedule_shadow_prediction(
            "general",
            patient,
            symptom_record,
        )

        # =========================================
        # API Response
        # =========================================

        return Response(
            {
                "message":
                    "General triage completed successfully.",

                "symptom_record_id":
                    symptom_record.id,

                "risk_result_id":
                    risk_result.id,

                "patient": {
                    "id": patient.id,
                    "name": patient.name,
                    "age": patient.age,
                },

                "risk_score":
                    risk_result.risk_score,

                "risk_level":
                    risk_result.risk_level,

                "main_reasons":
                    risk_data["main_reasons"],

                "recommendation":
                    risk_result.recommendation,

                "emergency_override":
                    risk_data["emergency_override"],

                "referral": (
                    {
                        "id": referral.id,
                        "type": referral.referral_type,
                        "status": referral.status,
                    }
                    if referral
                    else None
                ),

                "alerts_created": [
                    {
                        "id": alert.id,
                        "receiver_role":
                            alert.receiver_role,
                        "alert_type":
                            alert.alert_type,
                        "status":
                            alert.status,
                    }
                    for alert in alerts
                ],
            },
            status=status.HTTP_201_CREATED,
        )