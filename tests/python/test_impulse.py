"""The impulse engine: viva-impulse's events drive inflect-sim-core's sepsis_hybrid composite."""

import math
import unittest

import support


class ImpulseEngineTest(unittest.TestCase):
    @support.skip_unless_engine("impulse")
    def test_sepsis_hybrid_composite_runs_its_events(self):
        # Built as inflect-sim-core's own tests build it. With severity 3, viva-impulse's
        # ScheduledEvent starts the infection after the first second, which seeds the pathogen.
        from process_bigraph import Composite, allocate_core, gather_emitter_results
        from process_bigraph.emitter import RAMEmitter
        from viva_simulation_core.composites.sepsis_hybrid import make_sepsis_hybrid_composite
        from viva_simulation_core.composites.sepsis_sbml import extract_observables
        from viva_simulation_core.core import build_core
        from viva_simulation_core.engines import require

        core = require("impulse").build_core(build_core(allocate_core()))
        core.register_link("ram-emitter", RAMEmitter)
        doc = make_sepsis_hybrid_composite(severity=3, infection_start_s=1.0, interval_s=10.0)
        self.assertEqual(doc["infection"]["address"], "local:ScheduledEvent")
        simulation = Composite({"state": doc}, core=core)
        simulation.run(120.0)
        observables = extract_observables(gather_emitter_results(simulation)[("emitter",)])
        self.assertTrue(observables)
        for name, values in observables.items():
            with self.subTest(observable=name):
                self.assertGreaterEqual(len(values), 2)
                self.assertTrue(all(math.isfinite(value) for value in values), values)
        self.assertGreater(observables["blood_pathogen"][-1], 0.0)


if __name__ == "__main__":
    unittest.main()
