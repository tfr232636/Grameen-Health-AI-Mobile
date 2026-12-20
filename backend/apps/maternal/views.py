from django.db import transaction
from django.db.models import Q

from rest_framework import status
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from rest_framework.views import APIView

from ai_agents.alert_agent import create_maternal_alerts
from ai_agents.maternal_risk_agent import calculate_maternal_risk
from ai_agents.referral_agent import create_referral

from apps.referrals.models import Referral
from apps.risk.models import RiskResult

from ml_engine.services.shadow_service import schedule_shadow_prediction

from .models import MaternalRecord
from .serializers import MaternalRecordSerializer


# ============================================================
# CHW PATIENT ACCESS HELPER
# ============================================================

def can_chw_access_patient(user, patient):
    """
    CHW access rules:

    1. Explicitly assigned CHW can access the patient.

    2. For legacy patients without an assigned CHW,
       the CHW who created the patient retains access.

    3. A previous creator cannot access a patient
       explicitly assigned to another CHW.
    """

    if (
        not user.is_authenticated
        or not user.is_active
        or user.status != "active"
        or user.role != "chw"
    ):
        return False

    is_assigned_chw = (
        patient.assigned_chw_id == user.id
    )

    is_legacy_creator = (
        patient.assigned_chw_id is None
        and patient.created_by_id == user.id
    )

    return is_assigned_chw or is_legacy_creator


# ============================================================
# MATERNAL RISK ASSESSMENT
# ============================================================

class MaternalRiskView(APIView):

    permission_classes = [IsAuthenticated]

    @transaction.atomic
    def post(self, request):

        user = request.user

        # ----------------------------------------------------
        # Role and account status
        # ----------------------------------------------------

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
                        "to submit maternal data."
                    )
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # ----------------------------------------------------
        # Validate maternal input
        # ----------------------------------------------------

        serializer = MaternalRecordSerializer(
            data=request.data
        )

        patient_field = serializer.fields["patient"]

        if user.role == "patient":
            patient_field.queryset = (
                patient_field.queryset.filter(user=user)
            )

        elif user.role == "chw":
            patient_field.queryset = (
                patient_field.queryset.filter(
                    Q(assigned_chw=user)
                    |
                    Q(
                        assigned_chw__isnull=True,
                        created_by=user,
                    )
                )
            )

        serializer.is_valid(
            raise_exception=True
        )

        patient = serializer.validated_data[
            "patient"
        ]

        # ----------------------------------------------------
        # Patient-level authorization
        # ----------------------------------------------------

        if user.role == "patient":

            if patient.user_id != user.id:

                return Response(
                    {
                        "detail": (
                            "You can submit maternal data "
                            "only for your own patient profile."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        elif user.role == "chw":

            if not can_chw_access_patient(
                user,
                patient,
            ):

                return Response(
                    {
                        "detail": (
                            "You are not authorized to "
                            "submit maternal data "
                            "for this patient."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        # Admin permitted by role check.
        # Existing serializer performs maternal validation.

        # ----------------------------------------------------
        # Save maternal record
        # ----------------------------------------------------

        maternal_record = serializer.save()

        # ----------------------------------------------------
        # Maternal Risk Agent
        # ----------------------------------------------------

        risk_data = calculate_maternal_risk(
            patient,
            maternal_record,
        )

        # ----------------------------------------------------
        # Save Risk Result
        # ----------------------------------------------------

        risk_result = RiskResult.objects.create(
            patient=patient,
            case_type="maternal",
            source_record_id=maternal_record.id,
            risk_score=risk_data["risk_score"],
            risk_level=risk_data["risk_level"],
            main_reasons="\n".join(
                risk_data["main_reasons"]
            ),
            recommendation=risk_data[
                "recommendation"
            ],
            model_name="Rule-Based Maternal MVP Engine",
        )

        # ----------------------------------------------------
        # Referral Agent
        # ----------------------------------------------------

        referral = create_referral(
            patient=patient,
            risk_result=risk_result,
            requesting_user=user,
        )

        # ----------------------------------------------------
        # Alert Agent
        # ----------------------------------------------------

        alerts = create_maternal_alerts(
            patient=patient,
            risk_result=risk_result,
            requesting_user=user,
        ) or []

        # Experimental ML shadow prediction.
        # Existing rule-based decisions remain unchanged.
        from ml_engine.services.prediction_service import (
            MATERNAL_UNITS,
        )

        submitted_units = request.data.get(
            "measurement_units"
        )

        verified_units = (
            dict(MATERNAL_UNITS)
            if isinstance(submitted_units, dict)
            and submitted_units == MATERNAL_UNITS
            else None
        )

        schedule_shadow_prediction(
            "maternal",
            patient,
            maternal_record,
            measurement_units=verified_units,
        )

        # ----------------------------------------------------
        # API Response
        # ----------------------------------------------------

        return Response(
            {
                "message": (
                    "Maternal risk assessment "
                    "completed successfully."
                ),

                "maternal_record_id":
                    maternal_record.id,

                "risk_result_id":
                    risk_result.id,

                "patient": {
                    "id": patient.id,
                    "name": patient.name,
                    "age": patient.age,
                },

                "pregnancy_week":
                    maternal_record.pregnancy_week,

                "raw_score":
                    risk_data["raw_score"],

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


# ============================================================
# MATERNAL RECORD DETAIL
# ============================================================

class MaternalRecordDetailView(APIView):

    permission_classes = [IsAuthenticated]

    def get(self, request, pk):

        user = request.user

        # ----------------------------------------------------
        # Account status validation
        # ----------------------------------------------------

        if (
            not user.is_active
            or user.status != "active"
        ):
            return Response(
                {
                    "detail": "Access denied."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # ----------------------------------------------------
        # Retrieve maternal record
        # ----------------------------------------------------

        try:
            record = (
                MaternalRecord.objects
                .select_related("patient")
                .get(pk=pk)
            )

        except MaternalRecord.DoesNotExist:
            return Response(
                {
                    "detail":
                        "Maternal record not found."
                },
                status=status.HTTP_404_NOT_FOUND,
            )

        patient = record.patient

        # ----------------------------------------------------
        # Patient Authorization
        # ----------------------------------------------------

        if user.role == "patient":

            if patient.user_id != user.id:

                return Response(
                    {
                        "detail": "Access denied."
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        # ----------------------------------------------------
        # CHW Authorization
        # ----------------------------------------------------

        elif user.role == "chw":

            if not can_chw_access_patient(
                user,
                patient,
            ):

                return Response(
                    {
                        "detail": (
                            "You are not authorized "
                            "to view this maternal record."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        # ----------------------------------------------------
        # Doctor Authorization - specific assigned maternal case
        # ----------------------------------------------------

        elif user.role == "doctor":

            # An unassigned referral is visible in the shared doctor
            # queue, but does not grant standalone record access.
            # The doctor must own the referral for THIS maternal record.
            doctor_has_access = Referral.objects.filter(
                patient=patient,
                doctor=user,
                risk_result__case_type="maternal",
                risk_result__source_record_id=record.id,
            ).exists()

            if not doctor_has_access:

                return Response(
                    {
                        "detail": (
                            "You are not authorized to "
                            "view this maternal record."
                        )
                    },
                    status=status.HTTP_403_FORBIDDEN,
                )

        # ----------------------------------------------------
        # Admin / other roles
        # ----------------------------------------------------

        elif user.role != "admin":

            return Response(
                {
                    "detail": "Access denied."
                },
                status=status.HTTP_403_FORBIDDEN,
            )

        # ----------------------------------------------------
        # Serialize and Return
        # ----------------------------------------------------

        serializer = MaternalRecordSerializer(
            record
        )

        return Response(
            serializer.data,
            status=status.HTTP_200_OK,
        )