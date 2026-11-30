import 'package:flutter/material.dart';
import 'package:founder_os/l10n/app_localizations.dart';
import 'package:founder_os/presentation/common/app_buttons.dart';
import 'package:founder_os/presentation/team/widgets/agent_avatar.dart';
import 'package:founder_os/presentation/theme/app_colors.dart';
import 'package:founder_os/presentation/theme/app_metrics.dart';
import 'package:founder_os/presentation/theme/app_text_styles.dart';

/// Notun en çok uzunluğu; fazlası yazılamaz.
const noteMaxLength = 500;

/// Notu gönderir. Dönen metin kullanıcıya gösterilecek hata iletisidir;
/// `null` başarıdır.
typedef NoteSubmit = Future<String?> Function(String note);

/// D14–D15 · Not sayfası. Üç kullanım: kapıda "Düzelt", birleşmiş işe
/// "Düzeltme iste", "İstek ekle". Gönderimi sayfa yürütür: düğme istek
/// sürerken kapalıdır, hata sayfada görünür ve not korunur, başarıda sayfa
/// kapanır. Başarıyla kapandıysa true. [allowEmpty] notu isteğe bağlı kılar
/// (MA-2 "Geliştiriciye geri gönder"); boş gönderimde `onSubmit('')` çağrılır.
Future<bool> showNoteSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String fieldLabel,
  required String hint,
  required String submitLabel,
  required NoteSubmit onSubmit,
  String? hintAgent,
  bool allowEmpty = false,
}) async {
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: AppColors.of(context).scrim,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
      ),
      child: NoteSheet(
        title: title,
        body: body,
        fieldLabel: fieldLabel,
        hint: hint,
        hintAgent: hintAgent,
        allowEmpty: allowEmpty,
        submitLabel: submitLabel,
        onSubmit: onSubmit,
      ),
    ),
  );
  return result ?? false;
}

class NoteSheet extends StatefulWidget {
  const NoteSheet({
    required this.title,
    required this.body,
    required this.fieldLabel,
    required this.hint,
    required this.submitLabel,
    required this.onSubmit,
    this.hintAgent,
    this.allowEmpty = false,
    super.key,
  });

  final String title;
  final String body;
  final String fieldLabel;

  /// Kimin, ne zaman çalışacağını söyleyen satır.
  final String hint;

  /// İpucu satırındaki avatarın rolü; null ise avatar çizilmez.
  final String? hintAgent;
  final String submitLabel;
  final NoteSubmit onSubmit;

  /// Not boşken de gönderilebilir.
  final bool allowEmpty;

  @override
  State<NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<NoteSheet> {
  final _note = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _note.addListener(_changed);
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  bool get _canSubmit =>
      !_busy && (widget.allowEmpty || _note.text.trim().isNotEmpty);

  Future<void> _submit() async {
    if (!_canSubmit) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      error = await widget.onSubmit(_note.text.trim());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop(true);
    } else {
      setState(() => _error = error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final l = AppLocalizations.of(context);
    final error = _error;
    final agent = widget.hintAgent;
    // İstek sürerken sayfa kapanmaz: geri tuşu ve dışarı dokunma
    // (`PopScope`) ile aşağı sürükleme (sayfanın sürükleme tanıyıcısından
    // önce davranan boş tanıyıcı) yutulur; sonuç kullanıcıya ulaşır.
    return PopScope(
      canPop: !_busy,
      child: GestureDetector(
        onVerticalDragStart: _busy ? (_) {} : null,
        onVerticalDragUpdate: _busy ? (_) {} : null,
        onVerticalDragEnd: _busy ? (_) {} : null,
        child: _content(context, c, l, error, agent),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    AppColors c,
    AppLocalizations l,
    String? error,
    String? agent,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screen,
        AppSpacing.inner,
        AppSpacing.screen,
        AppSpacing.l,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // İçerik sığmazsa kayar; hata ve gönder düğmesi klavyenin üstünde
          // sabit kalır.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.line,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const SizedBox(width: 36, height: AppSpacing.xs),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  Semantics(
                    header: true,
                    child: Text(
                      widget.title,
                      style: AppTextStyles.titleL.copyWith(
                        color: c.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    widget.body,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.m),
                  ExcludeSemantics(
                    child: Text(
                      widget.fieldLabel,
                      style: AppTextStyles.label.copyWith(
                        color: c.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Semantics(
                    label: widget.fieldLabel,
                    child: TextField(
                      key: const ValueKey('note-sheet-field'),
                      controller: _note,
                      autofocus: true,
                      minLines: 4,
                      maxLines: 8,
                      maxLength: noteMaxLength,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      style: AppTextStyles.body.copyWith(color: c.textPrimary),
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.all(AppSpacing.fieldPadding),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      l.noteCounter(
                        _note.text.characters.length,
                        noteMaxLength,
                      ),
                      key: const ValueKey('note-sheet-counter'),
                      style: AppTextStyles.label.copyWith(
                        color: c.textMuted,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.s),
                  Row(
                    children: [
                      if (agent != null) ...[
                        ExcludeSemantics(
                          child: AgentAvatar(
                            agent: agent,
                            size: AppAvatar.card,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.inner),
                      ],
                      Expanded(
                        child: Text(
                          widget.hint,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: c.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (error != null) ...[
            const SizedBox(height: AppSpacing.inner),
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                key: const ValueKey('note-sheet-error'),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(color: c.statusNoGoFg),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.m),
          PrimaryButton(
            key: const ValueKey('note-sheet-submit'),
            label: widget.submitLabel,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}
