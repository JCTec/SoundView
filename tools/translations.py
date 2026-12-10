#!/usr/bin/env python3
"""Fill Spanish and French translations into SoundView's String Catalogs.

The catalogs are the source of truth and Xcode edits them in place; this script
exists so the initial es/fr pass is reviewable as text and repeatable after
`xcstringstool sync` adds keys. Existing translations are overwritten only for
keys listed here.

    python3 tools/translations.py
"""

from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CATALOG = ROOT / "SoundView" / "Resources" / "Localizable.xcstrings"
INFOPLIST_CATALOG = ROOT / "SoundView" / "Resources" / "InfoPlist.xcstrings"

# Developer-only or format-only keys: never translated.
DO_NOT_TRANSLATE = {"%@", "1:27.8", "Body", "Caption", "Headline", "Large Title"}

# key -> (es, fr). A dict value means plural variations: {"one": ..., "other": ...}.
T: dict[str, tuple] = {
    "%lld days ago": ({"one": "Hace %lld día", "other": "Hace %lld días"},
                      {"one": "Il y a %lld jour", "other": "Il y a %lld jours"}),
    "%lld stems": ({"one": "%lld pista", "other": "%lld pistas"},
                   {"one": "%lld piste", "other": "%lld pistes"}),
    "%lld stems · %@": ("Pistas: %lld · %@", "Pistes : %lld · %@"),
    "2 stems": ("2 pistas", "2 pistes"),
    "%@ of %@": ("%@ de %@", "%@ sur %@"),
    "%@ volume": ("Volumen: %@", "Volume : %@"),
    "Delete “%@”?": ("¿Eliminar «%@»?", "Supprimer « %@ » ?"),
    "Mute %@": ("Silenciar: %@", "Muet : %@"),
    "Muted": ("Silenciada", "Muette"),
    "Playback position": ("Posición de reproducción", "Position de lecture"),
    "Separating into %lld stems.": ("Separando en %lld pistas.", "Séparation en %lld pistes."),
    "Separation failed. %@": ("La separación falló. %@", "La séparation a échoué. %@"),
    "Separation finished. %lld stems ready.": ("Separación terminada. %lld pistas listas.", "Séparation terminée. %lld pistes prêtes."),
    "Separation progress": ("Progreso de la separación", "Progression de la séparation"),
    "Solo %@": ("Solo: %@", "Solo : %@"),
    "Swipe up or down to move through the song.":
        ("Desliza hacia arriba o hacia abajo para moverte por la canción.",
         "Balayez vers le haut ou le bas pour parcourir le morceau."),
    "4 stems": ("4 pistas", "4 pistes"),
    "6 stems": ("6 pistas", "6 pistes"),
    "4 or 6 stems give the cleanest separation. More stems can isolate extra parts, but bleed and artifacts increase.":
        ("Con 4 o 6 pistas la separación es más limpia. Más pistas pueden aislar partes adicionales, pero aumentan las fugas y los artefactos.",
         "Avec 4 ou 6 pistes, la séparation est la plus nette. Davantage de pistes isolent d’autres parties, mais les fuites et artefacts augmentent."),
    "48 kHz · WAV · peak ready": ("48 kHz · WAV · picos listos", "48 kHz · WAV · crêtes prêtes"),
    "About": ("Acerca de", "À propos"),
    "About SoundView": ("Acerca de SoundView", "À propos de SoundView"),
    "Accompaniment": ("Acompañamiento", "Accompagnement"),
    "All stems": ("Todas las pistas", "Toutes les pistes"),
    "Back 15 seconds": ("Retroceder 15 segundos", "Reculer de 15 secondes"),
    "Bass": ("Bajo", "Basse"),
    "Best quality": ("Mejor calidad", "Meilleure qualité"),
    "Cancel": ("Cancelar", "Annuler"),
    "Cancelled": ("Cancelado", "Annulé"),
    "Changes will sync when you're back online":
        ("Los cambios se sincronizarán cuando vuelvas a estar en línea",
         "Les modifications seront synchronisées à votre retour en ligne"),
    "Close": ("Cerrar", "Fermer"),
    "Could not read audio from “%@”.": ("No se pudo leer el audio de «%@».", "Impossible de lire l’audio de « %@ »."),
    "Current mix": ("Mezcla actual", "Mix actuel"),
    "Delete": ("Eliminar", "Supprimer"),
    "Demucs — credits & license": ("Demucs: créditos y licencia", "Demucs — crédits et licence"),
    "Desk": ("Mesa", "Console"),
    "Discard": ("Descartar", "Abandonner"),
    "Done": ("Listo", "OK"),
    "Done · %lld stems": ({"one": "Listo · %lld pista", "other": "Listo · %lld pistas"},
                          {"one": "Terminé · %lld piste", "other": "Terminé · %lld pistes"}),
    "Drums": ("Batería", "Batterie"),
    "EXPORT": ("EXPORTAR", "EXPORTER"),
    "Everything possible · quality may drop": ("Todo lo posible · la calidad puede bajar", "Tout ce qui est possible · la qualité peut baisser"),
    "Export": ("Exportar", "Exporter"),
    "Export this stem": ("Exportar esta pista", "Exporter cette piste"),
    "Export…": ("Exportar…", "Exporter…"),
    "Faster · simpler mix": ("Más rápido · mezcla más simple", "Plus rapide · mix plus simple"),
    "Format": ("Formato", "Format"),
    "Forward 15 seconds": ("Avanzar 15 segundos", "Avancer de 15 secondes"),
    "Found %lld stems so far… · ~%llds left": ("Pistas encontradas: %lld… · quedan ~%lld s", "Pistes trouvées : %lld… · encore ~%lld s"),
    "Guitar": ("Guitarra", "Guitare"),
    "How many stems?": ("¿Cuántas pistas?", "Combien de pistes ?"),
    "Import": ("Importar", "Importer"),
    "Import a song to separate stems.": ("Importa una canción para separar sus pistas.", "Importez un morceau pour en séparer les pistes."),
    "Keys": ("Teclados", "Claviers"),
    "Library": ("Biblioteca", "Bibliothèque"),
    "Loading waveform": ("Cargando forma de onda", "Chargement de la forme d’onde"),
    "Low energy": ("Poca energía", "Faible énergie"),
    "Max": ("Máx.", "Max"),
    "More detail · still strong quality": ("Más detalle · buena calidad", "Plus de détails · qualité toujours solide"),
    "Mute": ("Silenciar", "Muet"),
    "Not installed": ("No instalado", "Non installé"),
    "On this Mac": ("En este Mac", "Sur ce Mac"),
    "On this device · best quality.": ("En este dispositivo · máxima calidad.", "Sur cet appareil · qualité maximale."),
    "On this iPad": ("En este iPad", "Sur cet iPad"),
    "On this iPhone": ("En este iPhone", "Sur cet iPhone"),
    "Other": ("Otros", "Autres"),
    "PAUSED": ("EN PAUSA", "EN PAUSE"),
    "Package manifest is invalid: %@": ("El manifiesto del paquete no es válido: %@", "Le manifeste du paquet n’est pas valide : %@"),
    "Pause": ("Pausa", "Pause"),
    "Permission to read the selected file was denied.": ("Se denegó el permiso para leer el archivo seleccionado.", "L’autorisation de lire le fichier sélectionné a été refusée."),
    "Piano": ("Piano", "Piano"),
    "Pick at least one stem to export.": ("Elige al menos una pista para exportar.", "Choisissez au moins une piste à exporter."),
    "Play": ("Reproducir", "Lecture"),
    "Play/Pause": ("Reproducir/Pausa", "Lecture/Pause"),
    "Playback": ("Reproducción", "Lecture"),
    "Playhead": ("Cabezal", "Tête de lecture"),
    "Quality": ("Calidad", "Qualité"),
    "Quality %lld of %lld": ("Calidad %lld de %lld", "Qualité %lld sur %lld"),
    "RECORDING": ("GRABANDO", "ENREGISTREMENT"),
    "Ready to share.": ("Listo para compartir.", "Prêt à partager."),
    "Recommended": ("Recomendado", "Recommandé"),
    "Record": ("Grabar", "Enregistrer"),
    "Recorder": ("Grabadora", "Enregistreur"),
    "Return to playhead": ("Volver al cabezal", "Revenir à la tête de lecture"),
    "SEPARATING": ("SEPARANDO", "SÉPARATION"),
    "Select a song from the library.": ("Selecciona una canción de la biblioteca.", "Sélectionnez un morceau dans la bibliothèque."),
    "Separate": ("Separar", "Séparer"),
    "Separating · %@": ("Separando · %@", "Séparation · %@"),
    "Separation couldn’t finish. Try again.": ("La separación no pudo terminar. Inténtalo de nuevo.", "La séparation n’a pas pu aboutir. Réessayez."),
    "Separation is powered by Demucs, © Meta Platforms, Inc. and affiliates (github.com/facebookresearch/demucs). The Demucs source code is released under the MIT License.\n\nThe bundled htdemucs_ft model weights are released by Meta for research and personal use under CC-BY-NC 4.0. SoundView is a free, open-source, non-commercial project and bundles them on that basis. Separation runs on this device; no audio is sent to any server of ours.\n\nPaper: Alexandre Défossez, “Hybrid Transformers for Music Source Separation,” ISMIR 2023 (arXiv:2211.08553). Please cite it if you build on this work.": (
        "La separación funciona con Demucs, © Meta Platforms, Inc. y sus filiales (github.com/facebookresearch/demucs). El código fuente de Demucs se publica bajo la licencia MIT.\n\nMeta publica los pesos del modelo htdemucs_ft incluidos para uso de investigación y personal bajo CC-BY-NC 4.0. SoundView es un proyecto gratuito, de código abierto y sin fines comerciales, y los incluye sobre esa base. La separación se ejecuta en este dispositivo; no se envía audio a ningún servidor nuestro.\n\nArtículo: Alexandre Défossez, “Hybrid Transformers for Music Source Separation”, ISMIR 2023 (arXiv:2211.08553). Cítalo si construyes sobre este trabajo.",
        "La séparation repose sur Demucs, © Meta Platforms, Inc. et ses filiales (github.com/facebookresearch/demucs). Le code source de Demucs est publié sous licence MIT.\n\nLes poids du modèle htdemucs_ft inclus sont publiés par Meta pour un usage de recherche et personnel sous CC-BY-NC 4.0. SoundView est un projet gratuit, open source et non commercial, et les inclut sur cette base. La séparation s’exécute sur cet appareil ; aucun audio n’est envoyé à un serveur nous appartenant.\n\nArticle : Alexandre Défossez, « Hybrid Transformers for Music Source Separation », ISMIR 2023 (arXiv:2211.08553). Merci de le citer si vous vous appuyez sur ce travail."),
    "Separation model": ("Modelo de separación", "Modèle de séparation"),
    "Separation, mixing and export run on this device. SoundView sends nothing to any server of ours, and there is no account.":
        ("La separación, la mezcla y la exportación se ejecutan en este dispositivo. SoundView no envía nada a ningún servidor nuestro y no necesita cuenta.",
         "La séparation, le mixage et l’export s’exécutent sur cet appareil. SoundView n’envoie rien à un serveur nous appartenant, et aucun compte n’est nécessaire."),
    "Share": ("Compartir", "Partager"),
    "Skip Back 15s": ("Retroceder 15 s", "Reculer de 15 s"),
    "Skip Forward 15s": ("Avanzar 15 s", "Avancer de 15 s"),
    "Solo": ("Solo", "Solo"),
    "Song package “%@” was not found.": ("No se encontró el paquete de canción «%@».", "Le paquet de morceau « %@ » est introuvable."),
    "Songs": ("Canciones", "Morceaux"),
    "SoundView in iCloud Drive": ("SoundView en iCloud Drive", "SoundView dans iCloud Drive"),
    "Stems": ("Pistas", "Pistes"),
    "Stop & Save": ("Detener y guardar", "Arrêter et enregistrer"),
    "Storage location “%@” is not a folder.": ("La ubicación de almacenamiento «%@» no es una carpeta.", "L’emplacement de stockage « %@ » n’est pas un dossier."),
    "Studio": ("Estudio", "Studio"),
    "Studio separation uses Demucs (Hybrid Transformer Demucs, htdemucs_ft) by Meta AI Research. All four fine-tuned models are bundled and run on this device.":
        ("La separación de estudio usa Demucs (Hybrid Transformer Demucs, htdemucs_ft) de Meta AI Research. Los cuatro modelos ajustados vienen incluidos y se ejecutan en este dispositivo.",
         "La séparation studio utilise Demucs (Hybrid Transformer Demucs, htdemucs_ft) de Meta AI Research. Les quatre modèles affinés sont inclus et s’exécutent sur cet appareil."),
    "Studio separation · on this device": ("Separación de estudio · en este dispositivo", "Séparation studio · sur cet appareil"),
    "Synced with iCloud": ("Sincronizado con iCloud", "Synchronisé avec iCloud"),
    "Tap to record": ("Toca para grabar", "Touchez pour enregistrer"),
    "The studio model isn’t ready in this build yet.": ("El modelo de estudio aún no está listo en esta versión.", "Le modèle studio n’est pas encore prêt dans cette version."),
    "There are no stems to export yet.": ("Aún no hay pistas para exportar.", "Il n’y a pas encore de pistes à exporter."),
    "This file has no audio to separate.": ("Este archivo no tiene audio para separar.", "Ce fichier ne contient pas d’audio à séparer."),
    "Today": ("Hoy", "Aujourd’hui"),
    "Uploading to iCloud…": ("Subiendo a iCloud…", "Envoi vers iCloud…"),
    "Version %@ (%@)": ("Versión %@ (%@)", "Version %@ (%@)"),
    "Vocals": ("Voz", "Voix"),
    "Volume": ("Volumen", "Volume"),
    "Waveform": ("Forma de onda", "Forme d’onde"),
    "What": ("Qué", "Quoi"),
    "When iCloud is on, your library is stored in your own iCloud Drive. Otherwise it stays on this device.":
        ("Con iCloud activado, tu biblioteca se guarda en tu propio iCloud Drive. Si no, se queda en este dispositivo.",
         "Quand iCloud est activé, votre bibliothèque est stockée dans votre propre iCloud Drive. Sinon, elle reste sur cet appareil."),
    "Yesterday": ("Ayer", "Hier"),
    "Your privacy": ("Tu privacidad", "Votre confidentialité"),
    "level %@": ("nivel %@", "niveau %@"),
    "low energy": ("poca energía", "faible énergie"),
    "muted": ("silenciada", "muette"),
    "silent while another stem is soloed": ("en silencio mientras otra pista está en solo", "silencieuse pendant qu’une autre piste est en solo"),
    "soloed": ("en solo", "en solo"),
    "waveform loading": ("cargando forma de onda", "forme d’onde en chargement"),
}

# English plural variants for counted keys (the source string covers "other").
EN_PLURALS = {
    "%lld days ago": {"one": "%lld day ago", "other": "%lld days ago"},
    "%lld stems": {"one": "%lld stem", "other": "%lld stems"},
    "Done · %lld stems": {"one": "Done · %lld stem", "other": "Done · %lld stems"},
}

INFOPLIST = {
    "NSMicrophoneUsageDescription": (
        "SoundView needs the microphone to record audio for stem separation.",
        "SoundView necesita el micrófono para grabar audio y separarlo en pistas.",
        "SoundView a besoin du micro pour enregistrer de l’audio à séparer en pistes.",
    ),
}


def unit(value: str) -> dict:
    return {"stringUnit": {"state": "translated", "value": value}}


def localization(value) -> dict:
    if isinstance(value, dict):
        return {"variations": {"plural": {form: unit(text) for form, text in value.items()}}}
    return unit(value)


def fill_localizable() -> list[str]:
    catalog = json.loads(CATALOG.read_text())
    missing = []
    for key, entry in catalog["strings"].items():
        if key in DO_NOT_TRANSLATE:
            entry["shouldTranslate"] = False
            entry.pop("localizations", None)
            continue
        if key not in T:
            missing.append(key)
            continue
        es, fr = T[key]
        locs = entry.setdefault("localizations", {})
        locs["es"] = localization(es)
        locs["fr"] = localization(fr)
        if key in EN_PLURALS:
            locs["en"] = localization(EN_PLURALS[key])
    CATALOG.write_text(json.dumps(catalog, indent=2, ensure_ascii=False, sort_keys=True) + "\n")
    return missing


def fill_infoplist() -> None:
    strings = {}
    for key, (en, es, fr) in INFOPLIST.items():
        strings[key] = {
            "comment": "Privacy - Microphone Usage Description",
            "extractionState": "manual",
            "localizations": {"en": unit(en), "es": unit(es), "fr": unit(fr)},
        }
    catalog = {"sourceLanguage": "en", "strings": strings, "version": "1.0"}
    INFOPLIST_CATALOG.write_text(json.dumps(catalog, indent=2, ensure_ascii=False, sort_keys=True) + "\n")


if __name__ == "__main__":
    missing = fill_localizable()
    fill_infoplist()
    if missing:
        print("No translation for:")
        for key in missing:
            print(f"  {key!r}")
        raise SystemExit(1)
    print(f"Translated {len(T)} keys into es and fr.")
