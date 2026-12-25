"""Template tags for the NexusLIMS search page."""

from django import template
from django.conf import settings

from core_main_app.components.data.models import Data
from core_main_app.components.workspace.models import Workspace

register = template.Library()

INSTRUMENT_PATH = "Experiment.summary.instrument"


def _instrument_values(public_workspaces):
    if settings.MONGODB_INDEXING:
        # pylint: disable=import-outside-toplevel
        from core_main_app.components.mongo.models import MongoData

        return MongoData._get_collection().distinct(  # pylint: disable=protected-access
            f"dict_content.{INSTRUMENT_PATH}",
            {"workspace": {"$in": public_workspaces}},
        )
    lookup = "dict_content__" + INSTRUMENT_PATH.replace(".", "__")
    return (
        Data.objects.filter(workspace_id__in=public_workspaces)
        .values_list(lookup, flat=True)
        .distinct()
    )


@register.simple_tag
def nexuslims_instruments():
    """Return the names of the instruments that have public records, sorted."""
    public_workspaces = list(
        Workspace.objects.filter(is_public=True).values_list("id", flat=True),
    )
    names = set()
    for value in _instrument_values(public_workspaces):
        if isinstance(value, dict):
            value = value.get("#text")
        if isinstance(value, str) and value.strip():
            names.add(value.strip())
    return sorted(names, key=str.casefold)
