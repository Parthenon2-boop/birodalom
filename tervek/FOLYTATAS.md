# Félbemaradt munkák (2026-11-29)

1. **Asztali ikon hiányzik** a Heptarchiánál és a Birodalomnál.
   A launcher az első telepítéskor tesz parancsikont az asztalra:
   `launcher/scripts/launcher.gd` → `_asztali_parancsikon()` és `_parancsikonok_a_telepitettekhez()`.
   Meg kell nézni, miért nem jön létre ennél a két játéknál (pl. a `parancsikon_<kulcs>` jelző
   már be van állítva, vagy a „home” játékoknál más az .exe útja).
2. **Átkozott Ládák** – saját kalózos kockajáték (`tervek/atkozott-ladak/`):
   `SZABALYOK.md` a szabályok, `index.html` a böngészős prototípus (még nem tesztelt).
   A Zombie Dice csak műfaji minta; a név, téma, kockák és csavarok sajátok, nem klón.
3. **Állati Balhé** (volt Tollas Végzet): kész, v1.5.1. Leírás: a `tollas-vegzet` tároló `FEJLESZTES.md`-je.
