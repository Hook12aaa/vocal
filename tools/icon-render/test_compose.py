import unittest

import numpy as np

from compose import shrink


class ShrinkTests(unittest.TestCase):
    def test_each_plane_shrinks_to_the_asked_size_as_float32(self):
        planes = [np.zeros((1024, 1024)), np.zeros((1024, 1024))]
        shrunk = shrink(planes, 16)
        self.assertEqual([(p.shape, p.dtype) for p in shrunk], [((16, 16), np.float32), ((16, 16), np.float32)])

    def test_a_flat_plane_keeps_its_value(self):
        shrunk = shrink([np.full((1024, 1024), 200.0), np.full((1024, 1024), 31.0)], 64)
        self.assertTrue(np.allclose(shrunk[0], 200.0, atol=1e-3))
        self.assertTrue(np.allclose(shrunk[1], 31.0, atol=1e-3))

    def test_a_fine_checkerboard_averages_to_its_mean(self):
        checkerboard = np.indices((1024, 1024)).sum(axis=0) % 2 * 255.0
        shrunk = shrink([checkerboard], 16)
        self.assertTrue(np.allclose(shrunk[0], 127.5, atol=0.5))
