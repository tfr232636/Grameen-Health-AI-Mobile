from django.urls import path
from .views import (
    PatientListCreateView,
    PatientDetailView,
    PatientHistoryView,
    MyPatientProfileView,
    PatientDashboardSummaryView,
    AdminCHWListView,
    AdminPatientCHWAssignmentView,
)

urlpatterns = [
    path("", PatientListCreateView.as_view(), name="patient-list-create"),
    path("me/", MyPatientProfileView.as_view(), name="my-patient-profile"),
    path("me/dashboard/", PatientDashboardSummaryView.as_view(), name="patient-dashboard-summary"),
    path("assignment/chws/", AdminCHWListView.as_view(), name="admin-chw-list"),
    path("assignment/<int:pk>/", AdminPatientCHWAssignmentView.as_view(), name="admin-patient-chw-assignment"),
    path("<int:pk>/history/", PatientHistoryView.as_view(), name="patient-history"),
    path("<int:pk>/", PatientDetailView.as_view(), name="patient-detail"),
]
