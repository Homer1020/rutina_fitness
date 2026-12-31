import 'package:flutter/material.dart';

class ExerciseAttribution extends StatelessWidget {
  const ExerciseAttribution({
    super.key,
    this.imageAuthor,
    this.imageLicense,
    this.originSource,
    this.originAuthor,
    this.originLicense,
    this.originUrl,
    this.translationAuthor,
  });

  final String? imageAuthor;
  final String? imageLicense;
  final String? originSource;
  final String? originAuthor;
  final String? originLicense;
  final String? originUrl;
  final String? translationAuthor;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Atribución y uso responsable',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Ejercicios e imágenes: open-exercises-3d, CC BY-SA 4.0. '
              'Las traducciones o instrucciones pueden incluir contenido asistido por IA. '
              'La información no sustituye el consejo de un profesional de la salud.',
            ),
            if (imageAuthor != null && imageAuthor!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Crédito de la imagen: $imageAuthor'
                '${imageLicense == null ? '' : ' · Licencia: $imageLicense'}',
              ),
            ],
            if (originAuthor != null || originSource != null) ...[
              const SizedBox(height: 8),
              Text(
                'Procedencia del ejercicio: '
                '${originSource ?? 'fuente original'}'
                '${originAuthor == null ? '' : ' · $originAuthor'}'
                '${originLicense == null ? '' : ' · Licencia: $originLicense'}',
              ),
            ],
            if (translationAuthor != null && translationAuthor!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Traducción/instrucciones: $translationAuthor'),
            ],
            if (originUrl != null && originUrl!.isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(originUrl!),
            ],
            const SizedBox(height: 8),
            const SelectableText(
              'https://github.com/yupipi93/open-exercises-3d',
            ),
          ],
        ),
      ),
    );
  }
}
