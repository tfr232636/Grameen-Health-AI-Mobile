from django.db import transaction
from django.db.models import Exists, OuterRef, Q, Subquery

from rest_framework import status
from rest_framework.response import Response
from rest_framework.views import APIView

from apps.alerts.models import Alert
from apps.referrals.models import Referral
from apps.risk.models import RiskResult
from utils.permissions import IsCHW, IsDoctor

from .serializers import (
    CHWAlertSerializer,
    CHWHighRiskCaseSerializer,
)


# ============================================================
# CHW ACCESS HELPERS (EXISTING BEHAVIOR)
# ============================================================


def chw_patient_access(user):
    """Assigned CHW, or original creator when assignment is absent."""
    return (
        Q(patient__assigned_chw=user)
        |
        Q(
            patient__assigned_chw__isnull=True,
            patient__created_by=user,
        )
    )


def chw_alert_access(user):
    """Only CHWs with current patient access can see alerts."""
    return chw_patient_access(user)


class CHWAlertListView(APIView):
    permission_classes = [IsCHW]

    def get(self, request):
        alerts = (
            Alert.objects
            .filter(receiver_role="chw")
            .filter(chw_alert_access(request.user))
            .select_related(
                "patient",
                "risk_result",
            )
            .distinct()
            .order_by("-created_at")
        )

        serializer = CHWAlertSerializer(alerts, many=True)
        unread_count = alerts.filter(status="unread").count()

        return Response(
            {
                "unread_count": unread_count,
                "count": alerts.count(),
                "alerts": serializer.data,
            },
            status=status.HTTP_200_OK,
        )


class CHWAlertReadView(APIView):
    permission_classes = [IsCHW]

    def patch(self, request, pk):
        alert = (
            Alert.objects
            .filter(receiver_role="chw")
            .filter(chw_alert_access(request.user))
            .select_related("patient", "risk_result")
            .distinct()
            .filter(pk=pk)
            .first()
        )

        if alert is None:
            return Response(
                {"detail": "Alert not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        alert.status = "read"
        alert.save(update_fields=["status"])

        return Response(
            {
                "message": "Alert marked as read.",
                "alert": CHWAlertSerializer(alert).data,
            },
            status=status.HTTP_200_OK,
        )


class CHWHighRiskCasesView(APIView):
    permission_classes = [IsCHW]

    def get(self, request):
        cases = (
            RiskResult.objects
            .filter(
                chw_patient_access(request.user),
                risk_level__in=["High Risk", "Emergency"],
            )
            .select_related("patient")
            .distinct()
            .order_by("-created_at")
        )

        serializer = CHWHighRiskCaseSerializer(cases, many=True)

        return Response(
            {"count": cases.count(), "cases": serializer.data},
            status=status.HTTP_200_OK,
        )


# ============================================================
# DOCTOR ALERT ACCESS - SHARED QUEUE + ASSIGNED CASES
# ============================================================


def doctor_is_active(user):
    return (
        user.is_authenticated
        and user.is_active
        and user.role == "doctor"
        and user.status == "active"
    )


def doctor_alert_queryset(user):
    """
    Doctor alerts are linked to a referral via patient + risk result.

    - Assigned referral: ONLY its assigned doctor sees the alert.
    - Unassigned referral: visible in the shared doctor queue ONLY
      when no doctor has yet been assigned for that risk result.
    - Explicit alert receiver (if any) must also match this doctor.
    - Orphan alerts (without a matching referral) are not disclosed.

    The annotations avoid joining multiple referrals into duplicate
    alert records and work with historical receiver=None alerts.
    """
    matching_referrals = Referral.objects.filter(
        patient_id=OuterRef("patient_id"),
        risk_result_id=OuterRef("risk_result_id"),
    )

    owned_referrals = (
        matching_referrals
        .filter(doctor=user)
        .order_by("-created_at", "-pk")
    )
    shared_referrals = (
        matching_referrals
        .filter(
            doctor__isnull=True,
            status="pending",
            referral_type__in=[
                "Doctor Consultation",
                "Emergency Referral",
            ],
        )
        .order_by("-created_at", "-pk")
    )
    assigned_referrals = matching_referrals.filter(
        doctor__isnull=False
    )

    return (
        Alert.objects
        .filter(receiver_role="doctor")
        .filter(Q(receiver__isnull=True) | Q(receiver=user))
        .annotate(
            owned_referral_id=Subquery(
                owned_referrals.values("pk")[:1]
            ),
            shared_referral_id=Subquery(
                shared_referrals.values("pk")[:1]
            ),
            has_assigned_referral=Exists(assigned_referrals),
        )
        .filter(
            Q(owned_referral_id__isnull=False)
            |
            Q(
                shared_referral_id__isnull=False,
                has_assigned_referral=False,
            )
        )
        .select_related("patient", "risk_result")
        .order_by("-created_at", "-pk")
    )


def doctor_alert_data(alert, referral):
    """Send only the fields needed for an emergency alert card."""
    is_shared = referral.doctor_id is None

    return {
        "id": alert.id,
        "patient": {
            "id": alert.patient_id,
            "name": alert.patient.name,
        },
        "risk_result_id": alert.risk_result_id,
        "risk_level": alert.risk_result.risk_level,
        "risk_score": alert.risk_result.risk_score,
        "alert_type": alert.alert_type,
        "message": alert.message,
        "status": alert.status,
        "created_at": alert.created_at,
        "referral": {
            "id": referral.id,
            "referral_type": referral.referral_type,
            "status": referral.status,
            "doctor_id": referral.doctor_id,
        },
        "is_shared": is_shared,
        "can_mark_read": not is_shared,
    }


class DoctorAlertListView(APIView):
    """GET /api/doctor/alerts/"""
    permission_classes = [IsDoctor]

    def get(self, request):
        if not doctor_is_active(request.user):
            return Response(
                {"detail": "Doctor access denied."},
                status=status.HTTP_403_FORBIDDEN,
            )

        alerts = list(doctor_alert_queryset(request.user))

        referral_ids = {
            (alert.owned_referral_id or alert.shared_referral_id)
            for alert in alerts
        }
        referrals_by_id = Referral.objects.in_bulk(referral_ids)

        output = []
        unread_count = 0
        shared_count = 0

        for alert in alerts:
            referral_id = (
                alert.owned_referral_id
                or alert.shared_referral_id
            )
            referral = referrals_by_id.get(referral_id)
            if referral is None:
                continue

            output.append(doctor_alert_data(alert, referral))

            if alert.status == "unread":
                unread_count += 1
            if referral.doctor_id is None:
                shared_count += 1

        return Response(
            {
                "count": len(output),
                "unread_count": unread_count,
                "shared_count": shared_count,
                "alerts": output,
            },
            status=status.HTTP_200_OK,
        )


class DoctorAlertReadView(APIView):
    """PATCH /api/doctor/alerts/<pk>/read/"""
    permission_classes = [IsDoctor]

    @transaction.atomic
    def patch(self, request, pk):
        if not doctor_is_active(request.user):
            return Response(
                {"detail": "Doctor access denied."},
                status=status.HTTP_403_FORBIDDEN,
            )

        candidate = doctor_alert_queryset(request.user).filter(
            pk=pk
        ).first()

        if candidate is None:
            return Response(
                {"detail": "Alert not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        # Do not let one doctor dismiss a shared emergency alert
        # for every doctor before the referral is claimed.
        if candidate.owned_referral_id is None:
            return Response(
                {
                    "detail": (
                        "This alert is in the shared doctor queue. "
                        "Review/claim its referral first, then mark it as read."
                    )
                },
                status=status.HTTP_409_CONFLICT,
            )

        # Lock referral and verify ownership again to avoid a
        # race with a concurrent referral reassignment.
        referral = (
            Referral.objects
            .select_for_update()
            .filter(
                pk=candidate.owned_referral_id,
                doctor=request.user,
                patient_id=candidate.patient_id,
                risk_result_id=candidate.risk_result_id,
            )
            .first()
        )

        if referral is None:
            return Response(
                {"detail": "Alert not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        alert = Alert.objects.select_for_update().get(pk=pk)

        if (
            alert.receiver_role != "doctor"
            or (
                alert.receiver_id is not None
                and alert.receiver_id != request.user.id
            )
        ):
            return Response(
                {"detail": "Alert not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        if alert.status != "read":
            alert.status = "read"
            alert.save(update_fields=["status"])

        return Response(
            {
                "message": "Alert marked as read.",
                "alert": doctor_alert_data(alert, referral),
            },
            status=status.HTTP_200_OK,
        )
