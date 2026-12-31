import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../domain/goal.dart';
import '../domain/goal_templates.dart';
import '../goals_providers.dart';

class GoalFormScreen extends ConsumerStatefulWidget {
  const GoalFormScreen({super.key});

  @override
  ConsumerState<GoalFormScreen> createState() => _GoalFormScreenState();
}

class _GoalFormScreenState extends ConsumerState<GoalFormScreen> {
  static const _saveTimeout = Duration(seconds: 8);
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  DateTime _startDate = DateTime.now();
  DateTime? _endDate;
  int _weeklyTarget = 3;
  String? _selectedTemplateId;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate({required bool isStart}) async {
    final initialDate = isStart ? _startDate : _endDate ?? _startDate;
    final selected = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (isStart) {
        _startDate = selected;
      } else {
        _endDate = selected;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final goal = Goal(
      id: '',
      name: _nameController.text,
      weeklySessionsTarget: _weeklyTarget,
      startDate: DateTime(_startDate.year, _startDate.month, _startDate.day),
      endDate: _endDate == null
          ? null
          : DateTime(_endDate!.year, _endDate!.month, _endDate!.day),
    );
    if (goal.validationError case final error?) {
      setState(() => _errorMessage = error);
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    var timedOut = false;
    final save = ref.read(goalsRepositoryProvider).save(goal);
    save.then<void>(
      (_) {},
      onError: (Object error, StackTrace stackTrace) {
        if (timedOut) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('No se pudo sincronizar el objetivo: $error'),
            ),
          );
        }
      },
    );
    try {
      await save.timeout(_saveTimeout);
      if (mounted) context.pop();
    } on TimeoutException {
      timedOut = true;
      if (mounted) {
        context.pop();
        messenger.showSnackBar(
          const SnackBar(
            content: Text(
              'El objetivo quedó guardado localmente. Se sincronizará con '
              'Firebase cuando la conexión esté disponible.',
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
  Widget build(BuildContext context) {
    final selectedTemplate = goalTemplates
        .where((template) => template.id == _selectedTemplateId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Nuevo objetivo')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Plantillas rápidas',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              const Text('Elige una como punto de partida y personalízala.'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final template in goalTemplates)
                    ChoiceChip(
                      key: Key('goal-template-${template.id}'),
                      label: Text(template.name),
                      selected: template.id == _selectedTemplateId,
                      onSelected: _isSaving
                          ? null
                          : (selected) {
                              if (!selected) return;
                              setState(() {
                                _selectedTemplateId = template.id;
                                _nameController.text = template.name;
                                _weeklyTarget = template.weeklySessionsTarget;
                              });
                            },
                    ),
                ],
              ),
              if (selectedTemplate != null) ...[
                const SizedBox(height: 4),
                Text(selectedTemplate.description),
                const SizedBox(height: 4),
                Text(
                  'Incluye: ${selectedTemplate.workouts.map((workout) => workout.name).join(', ')}.',
                ),
                TextButton.icon(
                  onPressed: _isSaving
                      ? null
                      : () => context.push(
                          Uri(
                            path: '/planner/templates',
                            queryParameters: {
                              'template': selectedTemplate.id,
                              'goalName': _nameController.text,
                            },
                          ).toString(),
                        ),
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Programar objetivo y entrenamientos'),
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('goal-name'),
                controller: _nameController,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'Nombre del objetivo',
                  hintText: 'Ej. Ganar fuerza',
                ),
                validator: (value) => (value?.trim().length ?? 0) >= 3
                    ? null
                    : 'Escribe al menos 3 caracteres.',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                key: ValueKey('goal-weekly-target-$_weeklyTarget'),
                initialValue: _weeklyTarget,
                decoration: const InputDecoration(
                  labelText: 'Sesiones por semana',
                ),
                items: [
                  for (var target = 1; target <= 7; target++)
                    DropdownMenuItem(
                      value: target,
                      child: Text(
                        '$target ${target == 1 ? 'sesión' : 'sesiones'}',
                      ),
                    ),
                ],
                onChanged: _isSaving
                    ? null
                    : (value) {
                        if (value != null) {
                          setState(() {
                            _weeklyTarget = value;
                            _selectedTemplateId = null;
                          });
                        }
                      },
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Inicio'),
                subtitle: Text(_formatDate(_startDate)),
                trailing: const Icon(Icons.calendar_today_outlined),
                onTap: _isSaving ? null : () => _chooseDate(isStart: true),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Definir fecha de término'),
                value: _endDate != null,
                onChanged: _isSaving
                    ? null
                    : (hasEndDate) {
                        setState(() {
                          _endDate = hasEndDate ? _startDate : null;
                        });
                      },
              ),
              if (_endDate != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Término'),
                  subtitle: Text(_formatDate(_endDate!)),
                  trailing: const Icon(Icons.event_available_outlined),
                  onTap: _isSaving ? null : () => _chooseDate(isStart: false),
                ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('goal-save'),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Guardar objetivo'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
