from django.urls import path

from apps.alerts.views import (
    DoctorAlertListView,
    DoctorAlertReadView,
)

from .views import (
    DoctorReferredCasesView,
    DoctorCaseDetailView,
    DoctorReviewView,
    DoctorNoteBanglaTranslationView,
    DoctorNoteBanglaApprovalView,
    DoctorNoteBanglaRejectionView,
)


urlpatterns = [
    # Existing Doctor Referral APIs
    path(
        "cases/",
        DoctorReferredCasesView.as_view(),
        name="doctor-referred-cases",
    ),

    path(
        "cases/<int:pk>/",
        DoctorCaseDetailView.as_view(),
        name="doctor-case-detail",
    ),

    path(
        "cases/<int:pk>/review/",
        DoctorReviewView.as_view(),
        name="doctor-case-review",
    ),

    # Only the authoring doctor can manage this doctor's note translation.
    path(
        "notes/<int:pk>/translation/bn/",
        DoctorNoteBanglaTranslationView.as_view(),
        name="doctor-note-bangla-translation",
    ),
    path(
        "notes/<int:pk>/translation/bn/approve/",
        DoctorNoteBanglaApprovalView.as_view(),
        name="doctor-note-bangla-approve",
    ),
    path(
        "notes/<int:pk>/translation/bn/reject/",
        DoctorNoteBanglaRejectionView.as_view(),
        name="doctor-note-bangla-reject",
    ),

    # New Doctor Emergency Alert APIs
    path(
        "alerts/",
        DoctorAlertListView.as_view(),
        name="doctor-alert-list",
    ),

    path(
        "alerts/<int:pk>/read/",
        DoctorAlertReadView.as_view(),
        name="doctor-alert-read",
    ),
]