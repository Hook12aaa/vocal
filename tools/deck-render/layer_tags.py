class LayerTags:
    def __init__(self):
        self._names = {}

    def tag(self, ob, layer):
        ob["layer"] = layer
        self._names.setdefault(layer, []).append(ob.name)
        return ob

    def share(self, layer, names):
        self._names[layer] += names

    def forget(self, name):
        for names in self._names.values():
            if name in names:
                names.remove(name)

    def objects(self, layers):
        found = set()
        for layer in layers:
            found |= set(self._names[layer])
        return found
