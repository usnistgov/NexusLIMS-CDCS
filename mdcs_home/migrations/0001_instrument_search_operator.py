"""Add the "instrument" search operator used by the instrument filter."""

from django.db import migrations

NAME = "instrument"


def add_operator(apps, schema_editor):  # noqa: ARG001
    search_operator = apps.get_model(
        "core_explore_keyword_app", "SearchOperator"
    )
    search_operator.objects.get_or_create(
        name=NAME,
        defaults={
            "xpath_list": ["/Experiment/summary/instrument"],
            "dot_notation_list": ["Experiment.summary.instrument"],
        },
    )


def remove_operator(apps, schema_editor):  # noqa: ARG001
    search_operator = apps.get_model(
        "core_explore_keyword_app", "SearchOperator"
    )
    search_operator.objects.filter(name=NAME).delete()


class Migration(migrations.Migration):
    dependencies = [("core_explore_keyword_app", "0001_initial")]

    operations = [migrations.RunPython(add_operator, remove_operator)]
