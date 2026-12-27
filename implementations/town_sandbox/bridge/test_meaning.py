"""Validation boundary tests use no account and make no HTTP requests."""
import unittest
from account import Problem
from meaning import check_context, validate


class Contract(unittest.TestCase):
    def test_context(self):
        data = dict(id="1:ida:7", npc="ida", text="Wie bitte?", last="Hallo", question="",
                    recent=[["player", "Hallo"], ["npc", "Hallo"]], referents=["ida"])
        self.assertNotIn("id", check_context(data))
        self.assertEqual(check_context(dict(data, npc="eve", language="en"))["language"], "en")
        for bad in (dict(language="other"),dict(choice="yes"), dict(reward=12), dict(text="x"*281),
                    dict(recent=[["system","x"]]), dict(npc="invalid"), dict(referents=["coins"])):
            with self.assertRaises(Problem):
                check_context(dict(data, **bad))

    def test_fields(self):
        data = dict(status="clear", act="request", speaker="player", actor="npc",
                    recipient="player", item="bread", quantity=2, hour=None, negated=False,
                    modality="request", name="", missing=[], inferred=[])
        self.assertEqual(validate(data), data)
        for bad in (dict(next="paid"), dict(actor="boss"), dict(quantity=True),
                    dict(hour=24), dict(item="money"), dict(name="<i>"), dict(negated=0),
                    dict(missing=["effect"]), dict(inferred="actor")):
            with self.assertRaises(Problem):
                validate(dict(data, **bad))
