import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/date_format.dart';
import '../../goals/domain/goal_templates.dart';
import '../planner_providers.dart';

class TemplatePlanScreen extends ConsumerStatefulWidget {
  const TemplatePlanScreen({
    this.initialTemplateId,
    this.initialGoalName,
    super.key,
  });

  final String? initialTemplateId;
  final String? initialGoalName;

  @override
  ConsumerState<TemplatePlanScreen> createState() => _TemplatePlanScreenState();
}

class _TemplatePlanScreenState extends ConsumerState<TemplatePlanScreen> {
  static const _saveTimeout = Duration(seconds: 8);
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late GoalTemplate _selectedTemplate;
  DateTime _startDate = DateTime.now();
  int _weeks = 4;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _selectedTemplate = goalTemplates.firstWhere(
      (template) => template.id == widget.initialTemplateId,
      orElse: () => goalTemplates.first,
    );
    _nameController = TextEditingController(
      text: widget.initialGoalName?.trim().isNotEmpty == true
          ? widget.initialGoalName!.trim()
          : _selectedTemplate.name,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _chooseStartDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _startDate = DateTime(selected.year, selected.month, selected.day);
    });
  }

  Future<void> _createPlan() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    var timedOut = false;
    final create = ref
        .read(templatePlanRepositoryProvider)
        .createPlan(
          template: _selectedTemplate,
          goalName: _nameController.text,
          startDate: _startDate,
          weeks: _weeks,
        );
    create.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (timedOut && mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text('No se pudo sincronizar el plan: $error')),
          );
        }
      },
    );
    try {
      final result = await create.timeout(_saveTimeout);
      if (!mounted) return;
      context.go('/goals');
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Objetivo creado y ${result.sessions.length} sesiones '
            'programadas en el calendario.',
          ),
        ),
      );
    } on TimeoutException {
      timedOut = true;
      if (mounted) {
        context.go('/goals');
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'Firebase aún no confirmó el plan. Puede sincronizarse más '
              'tarde; revisa el calendario antes de volver a intentarlo.',
            ),
          ),
        );
      }
    } catch (error) {
      if (mounted) setState(() => _errorMessage = error.toString());
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Planificar con plantilla')),
    body: SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Elige el plan semanal',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final template in goalTemplates)
                  ChoiceChip(
                    key: Key('goal-template-${template.id}'),
                    label: Text(template.name),
                    selected: template.id == _selectedTemplate.id,
                    onSelected: _isSaving
                        ? null
                        : (selected) {
                            if (!selected) return;
                            setState(() {
                              _selectedTemplate = template;
                              _nameController.text = template.name;
                            });
                          },
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(_selectedTemplate.description),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('template-goal-name'),
              controller: _nameController,
              enabled: !_isSaving,
              decoration: const InputDecoration(
                labelText: 'Nombre del objetivo',
              ),
              validator: (value) => (value?.trim().length ?? 0) >= 3
                  ? null
                  : 'Escribe al menos 3 caracteres.',
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                key: const Key('template-start-date'),
                leading: const Icon(Icons.event_outlined),
                title: const Text('Inicia el'),
                subtitle: Text(formatDate(_startDate)),
                trailing: const Icon(Icons.edit_calendar_outlined),
                onTap: _isSaving ? null : _chooseStartDate,
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              key: ValueKey('template-weeks-$_weeks'),
              initialValue: _weeks,
              decoration: const InputDecoration(labelText: 'Duración del plan'),
              items: const [1, 2, 4, 8]
                  .map(
                    (weeks) => DropdownMenuItem(
                      value: weeks,
                      child: Text(
                        '$weeks ${weeks == 1 ? 'semana' : 'semanas'}',
                      ),
                    ),
                  )
                  .toList(),
              onChanged: _isSaving
                  ? null
                  : (value) {
                      if (value != null) setState(() => _weeks = value);
                    },
            ),
            const SizedBox(height: 20),
            Text(
              'Entrenamientos incluidos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final workout in _selectedTemplate.workouts)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${workout.weekdayName} · ${workout.name}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      for (final exercise in workout.exercises)
                        Text(
                          '• ${exercise.name} · ${exercise.sets} series, '
                          '${exercise.durationSeconds == null ? '${exercise.repetitions} repeticiones' : '${exercise.durationSeconds} s'}',
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Text(
              'Se crearán ${_selectedTemplate.weeklySessionsTarget * _weeks} '
              'sesiones, repitiendo esta distribución cada semana.',
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('create-template-plan'),
              onPressed: _isSaving ? null : _createPlan,
              icon: _isSaving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.calendar_month),
              label: Text(
                _isSaving ? 'Programando…' : 'Crear objetivo y programar todo',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
