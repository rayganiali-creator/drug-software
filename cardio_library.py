"""Cardiovascular reference expansion for the local medical bank.

Condition, symptom, test and medicine cards are paraphrased from NHS.uk pages
(NHS Website Content, Open Government Licence v3.0). Medicine cards and
interaction answers without an NHS medicine page use openFDA drug labels
(CC0 1.0) through their DailyMed label URL. Every entry cites its source.
"""

import cardio_data_conditions
import cardio_data_interactions
import cardio_data_interactions2
import cardio_data_medicines
import cardio_data_sideeffects


def rows():
    return (
        cardio_data_conditions.ENTRIES
        + cardio_data_medicines.ENTRIES
        + cardio_data_interactions.ENTRIES
        + cardio_data_interactions2.ENTRIES
        + cardio_data_sideeffects.ENTRIES
    )


def entries():
    return [(list(questions), text, source) for _, source, questions, text in rows()]


def counts():
    result = {}
    for category, _, _, _ in rows():
        result[category] = result.get(category, 0) + 1
    return result
