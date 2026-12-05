// lib/core/dialogs.dart
// Helpers de diálogos y bottom sheets compartidos de Rutero MDE
// Extraído de main.dart — Fase 6
// Nota: _RDSDialog y _RDSDialogAction renombrados a RDSDialog / RDSDialogAction
//       para ser accesibles desde archivos fuera de main.dart.

import 'package:flutter/material.dart';
import '../design_system_rutero.dart' show RDSColor, RDSRadius, RDSSpace, RDSType;
// Nota: design_system_rutero.dart vive en lib/ (un nivel arriba de lib/core/)

// Reemplaza los AlertDialog inline. Úsalo con showRDSDialog().
// En Fase 3 migrar todos los showDialog() a showRDSDialog().
class RDSDialog extends StatelessWidget {
  final String title;
  final String? message;
  final Widget? content;          // Contenido custom (alternativo a message)
  final List<RDSDialogAction> actions;

  const RDSDialog({
    super.key,
    required this.title,
    this.message,
    this.content,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: RDSColor.card,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: RDSRadius.bLg,
      side: BorderSide(color: RDSColor.borderSubtle)),
    title: Text(title,
      style: RDSType.headlineLg.copyWith(color: RDSColor.gold)),
    content: content ??
        (message != null
            ? Text(message!, style: RDSType.bodyMd)
            : null),
    actionsPadding: const EdgeInsets.fromLTRB(
      RDSSpace.md, 0, RDSSpace.md, RDSSpace.md),
    actions: actions.map((a) => TextButton(
      onPressed: a.onTap,
      child: Text(a.label,
        style: RDSType.labelMd.copyWith(
          color: a.isPrimary ? RDSColor.green : RDSColor.textMuted)))).toList());
}

class RDSDialogAction {
  final String label;
  final VoidCallback onTap;
  final bool isPrimary;
  const RDSDialogAction({
    required this.label,
    required this.onTap,
    this.isPrimary = false,
  });
}

// Helper global — reemplaza showDialog() inline
Future<void> showRDSDialog({
  required BuildContext context,
  required String title,
  String? message,
  Widget? content,
  required List<RDSDialogAction> actions,
}) => showDialog(
  context: context,
  builder: (_) => RDSDialog(
    title: title,
    message: message,
    content: content,
    actions: actions));

// ── Bottom Sheet estándar ────────────────────────────────────────────────
// Reemplaza los showModalBottomSheet inline (SOS, filtros, etc.)
Future<T?> showRDSSheet<T>({
  required BuildContext context,
  required Widget child,
  bool isScrollControlled = true,
}) => showModalBottomSheet<T>(
  context: context,
  backgroundColor: RDSColor.card,
  isScrollControlled: isScrollControlled,
  useSafeArea: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(RDSRadius.xl))),
  builder: (_) => Column(mainAxisSize: MainAxisSize.min, children: [
    // Drag handle
    Container(
      width: 40, height: 4,
      margin: const EdgeInsets.symmetric(vertical: RDSSpace.md),
      decoration: BoxDecoration(
        color: RDSColor.textMuted.withOpacity(0.30),
        borderRadius: RDSRadius.bFull)),
    child,
  ]));
