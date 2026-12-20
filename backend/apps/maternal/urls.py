from django.urls import path

from .views import (
    MaternalRiskView,
    MaternalRecordDetailView,
)


urlpatterns = [
    path(
        "",
        MaternalRiskView.as_view(),
        name="maternal-risk",
    ),

    path(
        "<int:pk>/",
        MaternalRecordDetailView.as_view(),
        name="maternal-record-detail",
    ),
]