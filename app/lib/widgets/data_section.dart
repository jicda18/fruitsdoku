import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../logic/progress_transfer.dart';
import '../models/progress.dart';
import '../services/audio_engine.dart';
import '../state/audio_controller.dart';
import '../state/progress_controller.dart';
import 'fruitsdoku_dialog.dart';

// Sección «Tus datos»: exporta el progreso al portapapeles e importa un texto
// exportado, fusionándolo con el actual.
class DataSection extends StatelessWidget {
  const DataSection({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Tus datos', style: textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(
          'Copia tu progreso para llevarlo a otro dispositivo o guardarlo.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          key: const ValueKey('export'),
          onPressed: () => _export(context),
          icon: const Icon(Icons.upload),
          label: const Text('Exportar'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('import'),
          onPressed: () => _import(context),
          icon: const Icon(Icons.download),
          label: const Text('Importar'),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context) async {
    context.read<AudioController>().play(Sfx.tap);
    final messenger = ScaffoldMessenger.of(context);
    final text = encodeTransfer(context.read<ProgressController>().progress);
    String message;
    try {
      await Clipboard.setData(ClipboardData(text: text));
      message = 'Progreso copiado al portapapeles';
    } on PlatformException {
      message = 'No se pudo copiar el progreso';
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _import(BuildContext context) async {
    final audio = context.read<AudioController>();
    final controller = context.read<ProgressController>();
    final messenger = ScaffoldMessenger.of(context);
    audio.play(Sfx.tap);

    final imported = await showFruitsdokuDialog<Progress>(
      context,
      builder: (_) => const _ImportDialog(),
    );
    if (imported == null || !context.mounted) return;

    final changed = mergeProgress(controller.progress, imported).changed;
    if (changed == 0) {
      messenger.showSnackBar(const SnackBar(content: Text('No hay nada nuevo que importar')));
      return;
    }
    final confirmed = await showFruitsdokuDialog<bool>(
      context,
      builder: (context) => AlertDialog(
        title: const Text('¿Importar progreso?', textAlign: TextAlign.center),
        content: Text(
          changed == 1 ? 'Se fusionará 1 nivel.' : 'Se fusionarán $changed niveles.',
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            key: const ValueKey('merge-cancel'),
            onPressed: () {
              audio.play(Sfx.tap);
              Navigator.of(context).pop(false);
            },
            child: const Text('Cancelar'),
          ),
          FilledButton(
            key: const ValueKey('merge-confirm'),
            onPressed: () {
              audio.play(Sfx.tap);
              Navigator.of(context).pop(true);
            },
            child: const Text('Importar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    controller.importProgress(imported);
    messenger.showSnackBar(const SnackBar(content: Text('Progreso importado')));
  }
}

// Diálogo para pegar el texto exportado. Devuelve el progreso leído, o null si
// se cancela.
class _ImportDialog extends StatefulWidget {
  const _ImportDialog();

  @override
  State<_ImportDialog> createState() => _ImportDialogState();
}

class _ImportDialogState extends State<_ImportDialog> {
  final _text = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    context.read<AudioController>().play(Sfx.tap);
    ClipboardData? data;
    try {
      data = await Clipboard.getData(Clipboard.kTextPlain);
    } on PlatformException {
      // En Web el navegador puede negar la lectura: queda pegar a mano.
      data = null;
    }
    if (!mounted || data?.text == null) return;
    setState(() {
      _text.text = data!.text!;
      _error = null;
    });
  }

  void _accept() {
    context.read<AudioController>().play(Sfx.tap);
    final levels = context.read<ProgressController>().levelsFile;
    final progress = decodeTransfer(_text.text, levels);
    if (progress == null) {
      setState(() => _error = 'El texto no es un progreso válido');
      return;
    }
    Navigator.of(context).pop(progress);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Importar progreso', textAlign: TextAlign.center),
    // Con el teclado abierto en un móvil pequeño no cabría entero.
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('import-text'),
          controller: _text,
          maxLines: 4,
          autocorrect: false,
          enableSuggestions: false,
          decoration: InputDecoration(
            hintText: 'Pega aquí el texto exportado',
            errorText: _error,
            border: const OutlineInputBorder(),
          ),
        ),
        TextButton.icon(
          key: const ValueKey('import-paste'),
          onPressed: _paste,
          icon: const Icon(Icons.paste),
          label: const Text('Pegar'),
        ),
      ],
    ),
    actions: [
      TextButton(
        key: const ValueKey('import-cancel'),
        onPressed: () {
          context.read<AudioController>().play(Sfx.tap);
          Navigator.of(context).pop();
        },
        child: const Text('Cancelar'),
      ),
      FilledButton(
        key: const ValueKey('import-accept'),
        onPressed: _accept,
        child: const Text('Continuar'),
      ),
    ],
  );
}
