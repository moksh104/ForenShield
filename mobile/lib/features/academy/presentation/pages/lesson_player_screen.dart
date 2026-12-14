import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/extensions/build_context_extension.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/foren_theme.dart';
import '../../../../core/utils/app_error_messages.dart';
import '../../../../routes/route_constants.dart';
import '../../domain/entities/lesson_entity.dart';
import '../providers/course_provider.dart';

/// Lesson Player Screen with interactive checklist, code snippet viewer, and complete CTA.
class LessonPlayerScreen extends ConsumerStatefulWidget {
  final String lessonId;

  const LessonPlayerScreen({super.key, required this.lessonId});

  @override
  ConsumerState<LessonPlayerScreen> createState() => _LessonPlayerScreenState();
}

class _LessonPlayerScreenState extends ConsumerState<LessonPlayerScreen> {
  LessonEntity? _lesson;
  bool _isLoading = true;
  bool _isMarking = false;

  @override
  void initState() {
    super.initState();
    _loadLesson();
  }

  Future<void> _loadLesson() async {
    final useCase = ref.read(loadLessonUseCaseProvider);
    final result = await useCase(widget.lessonId);
    result.when(
      success: (lesson) {
        if (mounted) {
          setState(() {
            _lesson = lesson;
            _isLoading = false;
          });
        }
      },
      failure: (_) {
        if (mounted) {
          setState(() => _isLoading = false);
          context.showErrorSnackBar(
            'We couldn\'t load this lesson right now. Please try again.',
          );
        }
      },
    );
  }

  Future<void> _toggleChecklist(int index) async {
    final lesson = _lesson;
    if (lesson == null) return;
    final updatedChecklist = List<LessonChecklistItemEntity>.from(
      lesson.checklist,
    );
    final current = updatedChecklist[index];
    updatedChecklist[index] = current.copyWith(isChecked: !current.isChecked);

    setState(() {
      _lesson = lesson.copyWith(checklist: updatedChecklist);
    });
  }

  Future<void> _markComplete() async {
    final lesson = _lesson;
    if (lesson == null) return;
    setState(() => _isMarking = true);

    final repo = ref.read(courseRepositoryProvider);
    final result = await repo.markLessonCompleted(lesson.id);

    if (!mounted) return;
    setState(() => _isMarking = false);

    result.when(
      success: (updated) {
        setState(() => _lesson = updated);
        context.showSuccessSnackBar('Lesson completed. +50 XP');
      },
      failure: (e) {
        context.showErrorSnackBar(
          AppErrorMessages.from(e, context: AppErrorContext.academy),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>()!;
    final academyColor = foren.academy.t500;

    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            color: theme.colorScheme.onSurface,
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(child: CircularProgressIndicator(color: academyColor)),
      );
    }

    final lesson = _lesson;
    if (lesson == null) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        appBar: AppBar(
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new, size: 18),
            color: theme.colorScheme.onSurface,
            onPressed: () => context.pop(),
          ),
        ),
        body: Center(
          child: Text(
            'We couldn\'t load this lesson right now. Please try again.',
            style: TextStyle(color: foren.textDisabled),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18),
          color: theme.colorScheme.onSurface,
          onPressed: () => context.pop(),
        ),
        title: Text(
          lesson.title,
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Overview Content
                    Text(
                      lesson.contentText,
                      style: TextStyle(
                        color: theme.colorScheme.onSurface,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Key Points Callout
                    _LessonCalloutCard(
                      icon: Icons.check_circle_outline_rounded,
                      accentColor: academyColor,
                      title: 'Key Points',
                      bullets: lesson.checklist.isNotEmpty
                          ? lesson.checklist.map((c) => c.label).toList()
                          : [
                              'Preserve volatile artifacts before isolating or rebooting hosts.',
                              'Cross-verify process, socket, and persistence indicators together.',
                              'Record cryptographic hashes to preserve chain of custody.',
                            ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    // Why It Matters Callout
                    _LessonCalloutCard(
                      icon: Icons.lightbulb_outline_rounded,
                      accentColor: foren.warning.t500,
                      title: 'Why It Matters',
                      body:
                          'Mastering "${lesson.title}" reduces mean-time-to-detect and ensures forensic evidence remains defensible during real incident investigations.',
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Practical Example / Code Snippet Block
                    if (lesson.codeSnippet != null &&
                        lesson.codeSnippet!.trim().isNotEmpty) ...[
                      Text(
                        'Practical Example',
                        style: TextStyle(
                          color: foren.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _CodeSnippetCard(
                        code: lesson.codeSnippet!,
                        language: lesson.codeLanguage ?? 'bash',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ] else ...[
                      _LessonCalloutCard(
                        icon: Icons.terminal_rounded,
                        accentColor: theme.colorScheme.primary,
                        title: 'Example Workflow',
                        body:
                            'Capture system telemetry first, correlate suspicious entries against baseline timelines, and validate findings against known indicators before escalating.',
                      ),
                      const SizedBox(height: AppSpacing.lg),
                    ],

                    // Practical Checklist Section
                    if (lesson.checklist.isNotEmpty) ...[
                      Text(
                        'Practical Checklist',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      ...List.generate(lesson.checklist.length, (i) {
                        final item = lesson.checklist[i];
                        return CheckboxListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            item.label,
                            style: TextStyle(
                              color: item.isChecked
                                  ? foren.textSecondary
                                  : theme.colorScheme.onSurface,
                              fontSize: 13,
                              decoration: item.isChecked
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                          value: item.isChecked,
                          activeColor: foren.success.t500,
                          checkColor: theme.colorScheme.onPrimary,
                          onChanged: (_) => _toggleChecklist(i),
                        );
                      }),
                      const SizedBox(height: AppSpacing.lg),
                    ],
                  ],
                ),
              ),
            ),

            // Navigation & Action Footer
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                border: Border(top: BorderSide(color: foren.borderSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: lesson.isCompleted || _isMarking
                          ? null
                          : _markComplete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: foren.success.t500,
                        disabledForegroundColor: foren.success.t500,
                        side: BorderSide(color: foren.success.t500),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.borderRadiusMd,
                        ),
                      ),
                      child: Text(
                        lesson.isCompleted ? 'Completed ✓' : 'Mark Complete',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (lesson.quizId != null) ...[
                    const SizedBox(width: AppSpacing.md),
                    ElevatedButton.icon(
                      onPressed: () {
                        context.push(
                          '${RouteConstants.quizScreen}/${lesson.quizId}',
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: academyColor,
                        foregroundColor: theme.scaffoldBackgroundColor,
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.borderRadiusMd,
                        ),
                      ),
                      icon: const Icon(Icons.quiz_outlined, size: 16),
                      label: const Text(
                        'Take Quiz',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonCalloutCard extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String title;
  final List<String> bullets;
  final String? body;

  const _LessonCalloutCard({
    required this.icon,
    required this.accentColor,
    required this.title,
    this.bullets = const [],
    this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foren = theme.extension<ForenColors>()!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: accentColor.withValues(alpha: 0.08),
        borderRadius: AppRadius.borderRadiusMd,
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accentColor),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          if (body != null && body!.isNotEmpty)
            Text(
              body!,
              style: TextStyle(
                color: foren.textSecondary,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          for (final b in bullets)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('• ', style: TextStyle(color: accentColor, fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      b,
                      style: TextStyle(
                        color: foren.textSecondary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CodeSnippetCard extends StatelessWidget {
  final String code;
  final String language;

  const _CodeSnippetCard({required this.code, required this.language});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final foren = theme.extension<ForenColors>()!;

    final lang = language.isEmpty ? 'bash' : language;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: foren.codeBlockBackground,
        borderRadius: AppRadius.borderRadiusMd,
        border: Border.all(color: foren.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: (isDark ? const Color(0xFF0284C7) : const Color(0xFF2563EB)).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  lang.toUpperCase(),
                  style: TextStyle(
                    color: isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFamily: 'monospace',
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              InkWell(
                borderRadius: BorderRadius.circular(4),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  context.showInfoSnackBar('Code copied to clipboard.');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Row(
                    children: [
                      Icon(Icons.copy_rounded, size: 12, color: foren.codeBlockMuted),
                      const SizedBox(width: AppSpacing.xs),
                      Text(
                        'Copy',
                        style: TextStyle(
                          color: foren.codeBlockMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Text(
              code,
              style: TextStyle(
                color: foren.codeBlockForeground,
                fontSize: 12.5,
                fontFamily: 'monospace',
                height: 1.45,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
