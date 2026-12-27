"""Offline checks. Never open a real profile or call a provider."""
import io
import json
from pathlib import Path
import tempfile
import threading
import time
import unittest
from unittest.mock import patch

import account
import service


class Tests(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        home = patch.object(account, "HOME", Path(temp.name))
        home.start()
        self.addCleanup(home.stop)
        self.profile = account.Account()
        self.addCleanup(self.profile.lock.close)

    def test_incomplete(self):
        for event in ("response.incomplete", "response.failed", "response.output_text.delta", "error"):
            with self.assertRaises(account.Problem):
                service.read_stream(io.BytesIO(b'data: {"type":"'+event.encode()+b'"}\n'),
                                    threading.Event(), time.monotonic())

    def test_no_extra_effects(self):
        frame = {k:v[0] for k,v in service.FIELDS.items()} | dict(quantity=None, negated=False)
        self.assertEqual(service.validate(frame), frame)
        for addition in (dict(quantity=True), dict(negated=0), dict(act="execute"), dict(money=30)):
            with self.assertRaises(account.Problem):
                service.validate(frame | addition)

    def test_no_permission(self):
        self.profile.save(access="test", scopes=["openid"])
        with self.assertRaises(account.Problem):
            self.profile.access()

    def test_lock(self):
        with self.assertRaises(account.Problem):
            account.Account()
        self.assertEqual((account.HOME/"account.json").stat().st_mode & 0o777,0o600)

    def test_automatic_rotation_and_scrubbing(self):
        p = self.profile
        p.save(access="a",refresh="b",scopes=list(account.PLAN),expires=time.time()+40)
        tokens = dict(access_token="c", refresh_token="d", expires_in=3600)
        with patch.object(p,"exchange",return_value=tokens) as exchange:
            self.assertEqual(p.access(),"c")
            self.assertEqual(p.access(),"c")
            exchange.assert_called_once_with(grant_type="refresh_token",refresh_token="b")
        self.assertEqual(json.loads((account.HOME/"account.json").read_text())["refresh"],"d")
        self.assertNotIn("access",service.dispatch(p,"status",{},None))
        error = account.Problem("revoked")
        error.code = "invalid_grant"
        with patch.object(p,"exchange",side_effect=error):
            with self.assertRaises(account.Problem):
                p.access(renew=True)
        self.assertIsNone(p.data.get("refresh"))

    def test_stops_on_uncertain_refresh(self):
        p = self.profile
        p.save(access="a",refresh="b",scopes=list(account.PLAN),expires=time.time()+40)
        with patch.object(p,"exchange",side_effect=TimeoutError) as exchange:
            with self.assertRaises(TimeoutError):
                p.access()
            with self.assertRaises(account.Problem):
                p.access()
            self.assertEqual(exchange.call_count,1)

    def test_quota_and_cancellation(self):
        self.profile.save(model="test", access="a",scopes=list(account.PLAN),expires=time.time()+400)
        failure = account.Problem("response.failed subscription_sharing_usage_limit_exceeded")
        stop = threading.Event()
        with patch.object(self.profile,"catalog",return_value={"test":"Test"}), patch.object(account,"request",side_effect=failure) as req:
            stop.set()
            with self.assertRaises(account.Problem):
                service.dispatch(self.profile,"interpret",dict(text="Hallo"),stop)
            req.assert_not_called()
            stop.clear()
            for _ in range(2):
                with self.assertRaises(account.Problem):
                    service.dispatch(self.profile,"interpret",dict(text="Hallo"),stop)
            self.assertEqual(req.call_count,1)
            self.assertTrue(self.profile.data["paused"])


if __name__ == "__main__":
    unittest.main()
