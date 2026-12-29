"""Synthetic unit tests for the Mac verifier. No device calls or persistent evidence."""
import json
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'tools'))
import phone_qa as qa


class Audit(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.base = Path(tmp.name)
        self.out = self.base / 'record-case'
        self.out.mkdir()

    def fixture(self, mode, failed=False, interrupted=False, fast=1140):
        count = 1200 if mode == 'soak' else 2
        (self.out/'run.json').write_text(json.dumps(dict(started=100,mode=mode)))
        rows = [dict(event='start', unix=101, mode=mode, system='iOS', render='unit-test'),
                dict(event='new_game', ms=500)]
        routes = ['rear', 'window', 'stairs-rear', 'stairs-rear-repeat', 'melee',
                  'pistol', 'food', 'first-night', 'furnish', 'second-floor']
        rows += [dict(event='check', route=r, ok=True, what='test') for r in routes]
        if failed:rows[-1]['ok']=False
        if mode == 'record':
            if not failed:rows[-1]['what']='isolated relaunch checkpoint'
            rows.append(dict(event='picture', at=1))
            (self.out/'record.mjpg').write_bytes(b'x')
        else:
            rows += [dict(event='district', zone=i) for i in range(3)]
            rows.append(dict(event='pursuit'))
        for i in range(count):
            rows.append(dict(event='second', frames=30 if i<fast else 28, second=i+1, ms=(i+1)*1000,
                             max_ms=37, slow_route='test', inactive=False, paused=False))
        if interrupted:
            rows.insert(-1,dict(event='lifecycle',ms=count*1000-5,inactive=True,paused=True))
        receipt = dict(mode=mode, checks=len(routes), failures=int(failed), pictures=int(mode=='record'),
                       seconds=count, samples_at_30=min(count,fast), pauses=0)
        rows.append(dict(event='done', ms=count*1000, **receipt))
        (self.out/(mode+'.jsonl')).write_text(''.join(json.dumps(r)+'\n' for r in rows))
        (self.out/(mode+'-done.txt')).write_text(json.dumps(receipt))
        (self.out/(mode+'-native.csv')).write_text(
            '# iPhone17,2 iOS SYNTHETIC 0.7.3 (13)\n'
            'unix_time,thermal_state,phys_footprint_B,resident_B,peak_rss_B\n'+
            ''.join(f'{101+i},0,1,1,1\n' for i in range(count+1)))

    def test_frame_threshold(self):
        self.fixture('soak')
        self.assertTrue(qa.audit(self.out,'soak')['passed'])
        self.fixture('soak',fast=1139)
        self.assertFalse(qa.audit(self.out,'soak')['passed'])

    def test_focus_loss_at_last_tick(self):
        self.fixture('soak',interrupted=True)
        self.assertFalse(qa.audit(self.out,'soak')['passed'])

    def test_repeated_listing(self):
        self.fixture('record')
        (self.out/'before.json').write_text('[1]')
        (self.out/'after.json').write_text('[1]')
        (self.out/'after.save').write_bytes(b'unit-test-placeholder')
        self.assertFalse(qa.audit(self.out,'record')['passed'])
        (self.out/'after.json').write_text('[2]')
        self.assertTrue(qa.audit(self.out,'record')['passed'])

    def test_failure_before_snapshot(self):
        self.fixture('record',failed=True)
        def transfer(_, path):
            self.assertNotEqual(path.name,'after.save')
            path.write_bytes((self.out/path.name).read_bytes())
        with patch.object(qa,'BASE',self.base), patch.object(qa,'BUILD',self.base), \
             patch.object(qa,'transfer',transfer), patch.object(qa,'phone',return_value='unit-test'), \
             patch.object(sys,'argv',['phone_qa','fetch','record']), patch('builtins.print'):
            self.assertEqual(qa.main(),1)
            self.assertFalse(qa.load(self.out/'summary.json')['passed'])
            self.assertTrue((self.out/'observed.jsonl').exists())


if __name__ == '__main__':
    unittest.main()
