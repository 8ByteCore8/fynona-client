import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/operations.dart';
import '../../l10n/gen/app_localizations.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show indentedName;
import '../operations/operation_labels.dart';
import '../profiles/profile_labels.dart';

const categoryNameFieldKey = ValueKey('category-name');
const categoryKindFieldKey = ValueKey('category-kind');
const categorySubmitKey = ValueKey('category-submit');
const categoryRenameKey = ValueKey('category-rename');
const categoryDeleteKey = ValueKey('category-delete');
const categoryAddChildKey = ValueKey('category-add-child');
const ruleCategoryFieldKey = ValueKey('rule-category');
const ruleCounterpartyFieldKey = ValueKey('rule-counterparty');
const ruleMccFieldKey = ValueKey('rule-mcc');
const ruleDescriptionFieldKey = ValueKey('rule-description');
const ruleAccountFieldKey = ValueKey('rule-account');
const rulePriorityFieldKey = ValueKey('rule-priority');
const ruleSubmitKey = ValueKey('rule-submit');
const ruleEditKey = ValueKey('rule-edit');
const ruleApplyKey = ValueKey('rule-apply');
const ruleDeleteKey = ValueKey('rule-delete');

ValueKey<String> categoryCreateKey(String profileId) =>
    ValueKey('category-create-$profileId');
ValueKey<String> categoryTileKey(String id) => ValueKey('category-$id');
ValueKey<String> categoryMenuKey(String id) => ValueKey('category-menu-$id');
ValueKey<String> ruleCreateKey(String profileId) =>
    ValueKey('rule-create-$profileId');
ValueKey<String> ruleTileKey(String id) => ValueKey('rule-$id');
ValueKey<String> ruleMenuKey(String id) => ValueKey('rule-menu-$id');

final _mcc = RegExp(r'^\d{4}$');

void _refresh(WidgetRef ref) {
  ref.invalidate(categoriesProvider);
  ref.invalidate(categoryRulesProvider);
  ref.read(operationsProvider.notifier).reload();
}

/// Ще → Категорії та правила (CLI-12): per profile, its category tree
/// (DOM-30) with the user's categories created, renamed and deleted, and its
/// rules (DOM-32) created, edited, deleted and applied to past operations.
/// Refusals show the server's own texts.
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final selected = ref.watch(selectedProfileProvider);
    return SettingsPage(
      title: l.moreCategories,
      children: [
        AsyncSection(
          provider: financeProfilesProvider,
          data: (profiles) {
            final shown = [
              for (final p in profiles)
                if (!p.archived && (selected == null || p.id == selected)) p,
            ];
            if (shown.isEmpty) {
              return SectionBody(child: Text(l.profilesEmpty));
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final p in shown) ...[
                  SectionTitle(l.categoriesOfProfile(p.name)),
                  _Categories(profile: p),
                  SectionTitle(l.rulesOfProfile(p.name)),
                  _Rules(profile: p),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

enum _CategoryAction { addChild, rename, delete }

class _Categories extends ConsumerWidget {
  const _Categories({required this.profile});

  final FinanceProfile profile;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    Category category,
    _CategoryAction action,
  ) async {
    final l = AppLocalizations.of(context);
    final transport = ref.read(apiTransportProvider);
    switch (action) {
      case _CategoryAction.addChild:
        final created = await showCategoryDialog(
          context,
          profileId: profile.id,
          parent: category,
        );
        if (created != null) _refresh(ref);
      case _CategoryAction.rename:
        await showFormDialog<bool>(
          context,
          title: l.commonRename,
          fields: [
            DialogField(
              key: categoryNameFieldKey,
              label: l.commonName,
              initialValue: category.name,
              validator: (v) => v.isEmpty ? l.commonNameRequired : null,
            ),
          ],
          action: l.commonSave,
          errorText: problemText,
          run: (values) async {
            final current = await transport.getVersionedCategory(category.id);
            await transport.updateVersionedCategory(
              category.id,
              CategoryUpdate(name: values.single),
              etag: current.etag,
            );
            return true;
          },
        );
        _refresh(ref);
      case _CategoryAction.delete:
        final confirmed = await confirmAction(
          context,
          message: l.categoryDeleteConfirm(category.name),
          action: l.commonDelete,
        );
        if (!confirmed) return;
        try {
          await transport.call(
            (api) => api.categories.deleteCategory(
              id: category.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
        } on Object catch (e) {
          if (context.mounted) showNotice(context, problemText(l, e));
        } finally {
          _refresh(ref);
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection(
          provider: categoriesProvider,
          data: (all) {
            final tree = categoryTree([
              for (final c in all)
                if (c.profileId == profile.id) c,
            ]);
            if (tree.isEmpty) {
              return SectionBody(child: Text(l.categoriesEmpty));
            }
            return Column(
              children: [
                for (final (c, depth) in tree)
                  ListTile(
                    key: categoryTileKey(c.id),
                    contentPadding: EdgeInsetsDirectional.only(
                      start:
                          FynonaTokens.spaceContentInset +
                          FynonaTokens.space16 * depth,
                      end: FynonaTokens.space8,
                    ),
                    title: Text(c.name),
                    subtitle: Text(
                      [
                        categoryKindLabel(l, c.kind),
                        if (c.system) l.categorySystem,
                      ].where((s) => s.isNotEmpty).join(' · '),
                    ),
                    leading: Icon(
                      c.system
                          ? Icons.lock_outline_rounded
                          : Icons.label_rounded,
                      color: colors.contentSecondary,
                    ),
                    trailing: PopupMenuButton<_CategoryAction>(
                      key: categoryMenuKey(c.id),
                      tooltip: l.commonActions(c.name),
                      onSelected: (a) => _act(context, ref, c, a),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          key: categoryAddChildKey,
                          value: _CategoryAction.addChild,
                          child: Text(l.categoryAddChild),
                        ),
                        if (!c.system) ...[
                          PopupMenuItem(
                            key: categoryRenameKey,
                            value: _CategoryAction.rename,
                            child: Text(l.commonRename),
                          ),
                          PopupMenuItem(
                            key: categoryDeleteKey,
                            value: _CategoryAction.delete,
                            child: Text(l.commonDelete),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: FynonaTokens.space8,
            ),
            child: TextButton.icon(
              key: categoryCreateKey(profile.id),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.categoryCreate),
              onPressed: () async {
                final created = await showCategoryDialog(
                  context,
                  profileId: profile.id,
                );
                if (created != null) _refresh(ref);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Creates a category in [profileId] (DOM-30): under [parent], taking its
/// kind, or at the top with a chosen kind.
Future<Category?> showCategoryDialog(
  BuildContext context, {
  required String profileId,
  Category? parent,
}) => showDialog<Category>(
  context: context,
  builder: (_) => _CategoryDialog(profileId: profileId, parent: parent),
);

class _CategoryDialog extends ConsumerStatefulWidget {
  const _CategoryDialog({required this.profileId, this.parent});

  final String profileId;
  final Category? parent;

  @override
  ConsumerState<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<_CategoryDialog>
    with AuthFormState {
  final _name = TextEditingController();
  CategoryKind _kind = CategoryKind.expense;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() => submit(() async {
    final parent = widget.parent;
    final key = newIdempotencyKey();
    final created = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.categories.createCategory(
            idempotencyKey: key,
            body: CategoryCreate(
              profileId: widget.profileId,
              parentId: parent?.id,
              kind: parent == null ? _kind : null,
              name: _name.text.trim(),
            ),
          ),
        );
    if (mounted) Navigator.pop(context, created);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final parent = widget.parent;
    final error = this.error;
    return AlertDialog(
      title: Text(
        parent == null ? l.categoryCreate : l.categoryCreateIn(parent.name),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (parent == null)
                DropdownButtonFormField<CategoryKind>(
                  key: categoryKindFieldKey,
                  initialValue: _kind,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l.operationKind),
                  items: [
                    for (final k in const [
                      CategoryKind.expense,
                      CategoryKind.income,
                    ])
                      DropdownMenuItem(
                        value: k,
                        child: Text(categoryKindLabel(l, k)),
                      ),
                  ],
                  onChanged: (v) => setState(() => _kind = v ?? _kind),
                ),
              TextFormField(
                key: categoryNameFieldKey,
                controller: _name,
                maxLength: 100,
                decoration: InputDecoration(labelText: l.commonName),
                validator: (v) =>
                    (v?.trim() ?? '').isEmpty ? l.commonNameRequired : null,
              ),
              if (error != null)
                AuthMessage(problemText(l, error), error: true),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          key: categorySubmitKey,
          onPressed: busy ? null : _create,
          child: Text(l.commonCreate),
        ),
      ],
    );
  }
}

enum _RuleAction { edit, apply, delete }

class _Rules extends ConsumerWidget {
  const _Rules({required this.profile});

  final FinanceProfile profile;

  Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    CategoryRule rule,
    _RuleAction action,
  ) async {
    final l = AppLocalizations.of(context);
    final transport = ref.read(apiTransportProvider);
    switch (action) {
      case _RuleAction.edit:
        final saved = await showRuleDialog(
          context,
          profileId: profile.id,
          rule: rule,
        );
        if (saved != null) _refresh(ref);
      case _RuleAction.apply:
        try {
          final applied = await transport.call(
            (api) => api.categories.applyCategoryRule(
              id: rule.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
          if (context.mounted) {
            showNotice(context, l.ruleApplied(applied.count));
          }
          ref.read(operationsProvider.notifier).reload();
        } on Object catch (e) {
          if (context.mounted) showNotice(context, problemText(l, e));
        }
      case _RuleAction.delete:
        final confirmed = await confirmAction(
          context,
          message: l.ruleDeleteConfirm,
          action: l.commonDelete,
        );
        if (!confirmed) return;
        try {
          await transport.call(
            (api) => api.categories.deleteCategoryRule(
              id: rule.id,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
        } on Object catch (e) {
          if (context.mounted) showNotice(context, problemText(l, e));
        } finally {
          ref.invalidate(categoryRulesProvider);
        }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c.name,
    };
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        a.id: a.name,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AsyncSection(
          provider: categoryRulesProvider,
          data: (all) {
            final rules = [
              for (final r in all)
                if (r.profileId == profile.id) r,
            ];
            if (rules.isEmpty) return SectionBody(child: Text(l.rulesEmpty));
            return Column(
              children: [
                for (final r in rules)
                  ListTile(
                    key: ruleTileKey(r.id),
                    leading: const Icon(Icons.rule_rounded),
                    title: Text(categories[r.categoryId] ?? r.categoryId),
                    subtitle: Text(
                      [
                        if (r.match.counterparty case final v?
                            when v.isNotEmpty)
                          l.ruleCounterpartyIs(v),
                        if (r.match.mcc case final v?) l.ruleMccIs(v.value),
                        if (r.match.description case final v? when v.isNotEmpty)
                          l.ruleDescriptionHas(v),
                        if (r.match.accountId case final v?)
                          l.ruleAccountIs(accounts[v] ?? v),
                        l.rulePriorityIs(r.priority),
                      ].join(' · '),
                    ),
                    trailing: PopupMenuButton<_RuleAction>(
                      key: ruleMenuKey(r.id),
                      tooltip: l.commonActions(categories[r.categoryId] ?? ''),
                      onSelected: (a) => _act(context, ref, r, a),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          key: ruleEditKey,
                          value: _RuleAction.edit,
                          child: Text(l.ruleEdit),
                        ),
                        PopupMenuItem(
                          key: ruleApplyKey,
                          value: _RuleAction.apply,
                          child: Text(l.ruleApply),
                        ),
                        PopupMenuItem(
                          key: ruleDeleteKey,
                          value: _RuleAction.delete,
                          child: Text(l.commonDelete),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: FynonaTokens.space8,
            ),
            child: TextButton.icon(
              key: ruleCreateKey(profile.id),
              icon: const Icon(Icons.add_rounded),
              label: Text(l.ruleCreate),
              onPressed: () async {
                final saved = await showRuleDialog(
                  context,
                  profileId: profile.id,
                );
                if (saved != null) ref.invalidate(categoryRulesProvider);
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Creates a rule in [profileId] or edits [rule] (DOM-32): the target
/// category, the criteria (counterparty, MCC, description substring,
/// account; at least one) and the priority.
Future<CategoryRule?> showRuleDialog(
  BuildContext context, {
  required String profileId,
  CategoryRule? rule,
}) => showDialog<CategoryRule>(
  context: context,
  builder: (_) => _RuleDialog(profileId: profileId, rule: rule),
);

class _RuleDialog extends ConsumerStatefulWidget {
  const _RuleDialog({required this.profileId, this.rule});

  final String profileId;
  final CategoryRule? rule;

  @override
  ConsumerState<_RuleDialog> createState() => _RuleDialogState();
}

class _RuleDialogState extends ConsumerState<_RuleDialog> with AuthFormState {
  late final CategoryRuleMatch? _match = widget.rule?.match;
  late String? _categoryId = widget.rule?.categoryId;
  late String? _accountId = _match?.accountId;
  late final _counterparty = TextEditingController(
    text: _match?.counterparty ?? '',
  );
  late final _mccField = TextEditingController(text: _match?.mcc?.value ?? '');
  late final _description = TextEditingController(
    text: _match?.description ?? '',
  );
  late final _priority = TextEditingController(
    text: (widget.rule?.priority ?? 100).toString(),
  );

  @override
  void dispose() {
    _counterparty.dispose();
    _mccField.dispose();
    _description.dispose();
    _priority.dispose();
    super.dispose();
  }

  String? _text(TextEditingController c) {
    final v = c.text.trim();
    return v.isEmpty ? null : v;
  }

  CategoryRuleMatch get _matchValue => CategoryRuleMatch(
    counterparty: _text(_counterparty),
    mcc: switch (_text(_mccField)) {
      null => null,
      final v => Mcc(v),
    },
    description: _text(_description),
    accountId: _accountId,
  );

  bool get _hasCriterion =>
      _text(_counterparty) != null ||
      _text(_mccField) != null ||
      _text(_description) != null ||
      _accountId != null;

  Future<void> _save() => submit(() async {
    final transport = ref.read(apiTransportProvider);
    final rule = widget.rule;
    final priority = int.parse(_priority.text.trim());
    final CategoryRule saved;
    if (rule == null) {
      final key = newIdempotencyKey();
      saved = await transport.call(
        (api) => api.categories.createCategoryRule(
          idempotencyKey: key,
          body: CategoryRuleCreate(
            profileId: widget.profileId,
            categoryId: _categoryId!,
            match: _matchValue,
            priority: priority,
          ),
        ),
      );
    } else {
      final current = await transport.getVersionedCategoryRule(rule.id);
      saved = (await transport.updateVersionedCategoryRule(
        rule.id,
        CategoryRuleUpdate(
          categoryId: _categoryId,
          match: _matchValue,
          priority: priority,
        ),
        etag: current.etag,
      )).value;
    }
    if (mounted) Navigator.pop(context, saved);
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final categories = categoryTree([
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        if (c.profileId == widget.profileId && c.kind != null) c,
    ]);
    final accounts = [
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        if (a.profileId == widget.profileId) a,
    ];
    final error = this.error;
    return AlertDialog(
      title: Text(widget.rule == null ? l.ruleCreate : l.ruleEdit),
      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<String>(
                key: ruleCategoryFieldKey,
                initialValue: categories.any((e) => e.$1.id == _categoryId)
                    ? _categoryId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.ruleCategory),
                items: [
                  for (final (c, depth) in categories)
                    DropdownMenuItem(
                      value: c.id,
                      child: Text(indentedName(c, depth)),
                    ),
                ],
                onChanged: (v) => setState(() => _categoryId = v),
                validator: (v) => v == null ? l.ruleCategoryRequired : null,
              ),
              TextFormField(
                key: ruleCounterpartyFieldKey,
                controller: _counterparty,
                decoration: InputDecoration(labelText: l.ruleCounterparty),
              ),
              TextFormField(
                key: ruleMccFieldKey,
                controller: _mccField,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: l.ruleMcc),
                validator: (v) {
                  final text = v?.trim() ?? '';
                  return text.isEmpty || _mcc.hasMatch(text)
                      ? null
                      : l.ruleMccInvalid;
                },
              ),
              TextFormField(
                key: ruleDescriptionFieldKey,
                controller: _description,
                decoration: InputDecoration(labelText: l.ruleDescription),
              ),
              DropdownButtonFormField<String?>(
                key: ruleAccountFieldKey,
                initialValue: accounts.any((a) => a.id == _accountId)
                    ? _accountId
                    : null,
                isExpanded: true,
                decoration: InputDecoration(labelText: l.operationAccount),
                items: [
                  DropdownMenuItem(child: Text(l.operationsFilterAny)),
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _accountId = v),
                validator: (_) => _hasCriterion ? null : l.ruleMatchRequired,
              ),
              TextFormField(
                key: rulePriorityFieldKey,
                controller: _priority,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l.rulePriority,
                  helperText: l.rulePriorityHint,
                ),
                validator: (v) => int.tryParse(v?.trim() ?? '') == null
                    ? l.rulePriorityInvalid
                    : null,
              ),
              if (error != null)
                AuthMessage(problemText(l, error), error: true),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: busy ? null : () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          key: ruleSubmitKey,
          onPressed: busy ? null : _save,
          child: Text(widget.rule == null ? l.commonCreate : l.commonSave),
        ),
      ],
    );
  }
}
