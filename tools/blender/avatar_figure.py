"""The player's body for build_worn_armour.py. SHAPE must match build_avatar.py, or armour will not fit."""

SHAPE = dict(chest=1.04, shoulders=1.05, waist=0.97, forearm=1.04,
             hand=1.08, foot=1.04, head=1.04, calf=1.03)


def figure(kit, name="Avatar"):
    return kit["Figure"](name, SHAPE, detail=1, head="neutral", head_look={"hair_style": "bald"}).build()
