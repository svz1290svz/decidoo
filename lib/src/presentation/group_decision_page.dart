import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_api.dart';

class GroupDecisionPage extends StatefulWidget {
  const GroupDecisionPage({super.key, required this.api});
  final AppApi api;

  @override
  State<GroupDecisionPage> createState() => _GroupDecisionPageState();
}

class _GroupDecisionPageState extends State<GroupDecisionPage> {
  final _name = TextEditingController(text: 'Ofis öğle yemeği');
  final _invite = TextEditingController();
  final _minBudget = TextEditingController();
  final _maxBudget = TextEditingController();
  final _cuisines = TextEditingController();
  final _mealTypes = TextEditingController(text: 'Öğle yemeği');
  final _disliked = TextEditingController();
  final _allergens = TextEditingController();
  List<Map<String, dynamic>> _groups = [];
  Map<String, dynamic>? _group;
  bool _loading = false;
  bool _vegetarian = false;
  bool _vegan = false;
  bool _halal = false;
  bool _glutenFree = false;
  bool _lactoseFree = false;
  bool _healthDataConsent = false;
  String? _message;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadGroups();
    _pollTimer = Timer.periodic(const Duration(seconds: 7), (_) => _refreshSilently());
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _name.dispose();
    _invite.dispose();
    _minBudget.dispose();
    _maxBudget.dispose();
    _cuisines.dispose();
    _mealTypes.dispose();
    _disliked.dispose();
    _allergens.dispose();
    super.dispose();
  }

  List<String> _items(String value) => value
      .split(',')
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toSet()
      .toList();

  Future<void> _run(Future<void> Function() action) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      await action();
    } on AppApiException catch (error) {
      if (mounted) setState(() => _message = _friendly(error.code));
    } catch (_) {
      if (mounted) setState(() => _message = 'İşlem tamamlanamadı. Tekrar deneyin.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _friendly(String code) => switch (code) {
    'AUTH_REQUIRED' => 'Grup kararı için giriş yapmalısınız.',
    'NEED_MORE_MEMBERS' => 'Öneri oluşturmak için en az 2 kişi katılmalı.',
    'ALL_PREFERENCES_REQUIRED' => 'Önce tüm katılımcılar tercihlerini kaydetmeli.',
    'NO_SAFE_COMMON_OPTIONS' => 'Herkesin kısıtlarına uygun ortak menü bulunamadı.',
    'NO_COMMON_BUDGET' => 'Katılımcıların bütçeleri kesişmiyor.',
    'PREFERENCES_LOCKED' => 'Oylama başladı; tercihler bu tur için kilitlendi.',
    'GROUP_FULL' => 'Bu grup 20 katılımcı sınırına ulaştı.',
    'GROUP_NOT_AVAILABLE' => 'Davet kodu geçersiz veya süresi dolmuş.',
    'GROUP_LOCKED' => 'Bu grupta katılım kapatıldı.',
    _ => code,
  };

  Future<void> _loadGroups() async {
    await _run(() async {
      _groups = await widget.api.decisionGroups();
      if (_group != null) {
        _group = await widget.api.decisionGroup(_group!['id'].toString());
      }
      if (mounted) setState(() {});
    });
  }

  Future<void> _refreshSilently() async {
    if (!mounted || _loading) return;
    try {
      final activeGroup = _group;
      if (activeGroup == null) {
        _groups = await widget.api.decisionGroups();
      } else {
        _group = await widget.api.decisionGroup(activeGroup['id'].toString());
        _groups = await widget.api.decisionGroups();
      }
      if (mounted) setState(() {});
    } catch (_) {
      // Polling is best-effort; preserve the last successfully loaded state.
    }
  }

  Future<void> _openGroup(String id) async {
    await _run(() async {
      _group = await widget.api.decisionGroup(id);
      _groups = await widget.api.decisionGroups();
      if (mounted) setState(() {});
    });
  }

  Future<void> _create() async {
    await _run(() async {
      final group = await widget.api.createDecisionGroup(_name.text.trim());
      _group = await widget.api.decisionGroup(group['id'].toString());
      _groups = await widget.api.decisionGroups();
      if (mounted) setState(() {});
    });
  }

  Future<void> _join() async {
    await _run(() async {
      final id = await widget.api.joinDecisionGroup(_invite.text.trim());
      _group = await widget.api.decisionGroup(id);
      _groups = await widget.api.decisionGroups();
      if (mounted) setState(() {});
    });
  }

  Future<void> _savePreferences() async {
    final group = _group;
    if (group == null) return;
    final minBudget = _minBudget.text.trim().isEmpty ? null : double.tryParse(_minBudget.text.replaceAll(',', '.'));
    final maxBudget = _maxBudget.text.trim().isEmpty ? null : double.tryParse(_maxBudget.text.replaceAll(',', '.'));
    if ((_allergens.text.trim().isNotEmpty || _lactoseFree || _glutenFree) && !_healthDataConsent) {
      setState(() => _message = 'Alerjen veya sağlıkla ilgili beslenme kısıtlarınızın grup üyeleriyle paylaşılması için açık rıza vermelisiniz.');
      return;
    }
    if ((_minBudget.text.trim().isNotEmpty && minBudget == null) ||
        (_maxBudget.text.trim().isNotEmpty && maxBudget == null) ||
        (minBudget != null && maxBudget != null && minBudget > maxBudget)) {
      setState(() => _message = 'Bütçe aralığını geçerli şekilde girin.');
      return;
    }
    await _run(() async {
      await widget.api.saveDecisionPreferences(group['id'].toString(), {
        if (minBudget != null) 'minBudget': minBudget,
        if (maxBudget != null) 'maxBudget': maxBudget,
        'favoriteCuisines': _items(_cuisines.text),
        'preferredMealTypes': _items(_mealTypes.text),
        'dislikedIngredients': _items(_disliked.text),
        'allergens': _items(_allergens.text),
        'vegetarian': _vegetarian,
        'vegan': _vegan,
        'halalOnly': _halal,
        'glutenFree': _glutenFree,
        'lactoseFree': _lactoseFree,
        'healthDataConsent': _healthDataConsent,
      });
      _group = await widget.api.decisionGroup(group['id'].toString());
      if (mounted) setState(() => _message = 'Tercihler grup üyeleriyle paylaşıldı.');
    });
  }

  Future<void> _recommend() async {
    final group = _group;
    if (group == null) return;
    await _run(() async {
      await widget.api.generateGroupRecommendations(group['id'].toString());
      _group = await widget.api.decisionGroup(group['id'].toString());
      if (mounted) setState(() => _message = 'Ortak öneriler hazır. Herkes oy kullanabilir.');
    });
  }

  Future<void> _vote(String candidateId) async {
    final group = _group;
    if (group == null) return;
    await _run(() async {
      await widget.api.voteDecisionGroup(group['id'].toString(), candidateId);
      _group = await widget.api.decisionGroup(group['id'].toString());
      if (mounted) setState(() => _message = 'Oyunuz kaydedildi.');
    });
  }

  Future<void> _leave() async {
    final group = _group;
    if (group == null) return;
    await _run(() async {
      await widget.api.leaveDecisionGroup(group['id'].toString());
      _group = null;
      _groups = await widget.api.decisionGroups();
      if (mounted) setState(() => _message = 'Gruptan ayrıldınız.');
    });
  }

  Future<void> _close() async {
    final group = _group;
    if (group == null) return;
    await _run(() async {
      await widget.api.closeDecisionGroup(group['id'].toString());
      _group = await widget.api.decisionGroup(group['id'].toString());
      if (mounted) setState(() => _message = 'Grup kararı tamamlandı.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final group = _group;
    final members = (group?['members'] as List? ?? const []).cast<Map<String, dynamic>>();
    final candidates = (group?['candidates'] as List? ?? const []).cast<Map<String, dynamic>>();
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text('Birlikte Karar Ver', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        const Text('Arkadaşlarını davet et, tercihleri birlikte değerlendir ve oylamayla karar ver.', style: TextStyle(color: Colors.white70)),
        const SizedBox(height: 18),
        if (_message != null) Card(child: Padding(padding: const EdgeInsets.all(12), child: Text(_message!))),
        if (group == null) ...[
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Yeni grup adı')),
          const SizedBox(height: 8),
          FilledButton(onPressed: _loading ? null : _create, child: const Text('Grup oluştur ve davet kodu al')),
          const SizedBox(height: 14),
          const Divider(),
          TextField(controller: _invite, textCapitalization: TextCapitalization.characters, decoration: const InputDecoration(labelText: 'Davet kodu')),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _loading ? null : _join, child: const Text('Davet koduyla katıl')),
          const SizedBox(height: 18),
          const Text('Gruplarım', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ..._groups.map((item) => ListTile(
            title: Text(item['name']?.toString() ?? 'Grup'),
            subtitle: Text('${item['memberCount']} katılımcı · ${item['status']}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openGroup(item['id'].toString()),
          )),
        ] else ...[
          Row(children: [
            Expanded(child: Text(group['name']?.toString() ?? 'Grup', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
            IconButton(onPressed: _loading ? null : () => _openGroup(group['id'].toString()), icon: const Icon(Icons.refresh)),
          ]),
          Card(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Davet kodu', style: TextStyle(color: Colors.white70)),
              SelectableText(group['inviteCode']?.toString() ?? '—', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: 2)),
              Text('${members.length}/20 kişi · ${group['status']}'),
            ]),
          )),
          const SizedBox(height: 12),
          const Text('Katılımcı tercihleri', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ...members.map((member) {
            final pref = member['preference'] as Map?;
            return Card(child: ListTile(
              title: Text(member['displayName']?.toString() ?? 'Katılımcı'),
              subtitle: Text(pref == null ? 'Henüz tercih girmedi' : [
                if ((pref['favoriteCuisines'] as List? ?? const []).isNotEmpty) 'Mutfak: ${(pref['favoriteCuisines'] as List).join(', ')}',
                if ((pref['allergens'] as List? ?? const []).isNotEmpty) 'Alerjen: ${(pref['allergens'] as List).join(', ')}',
                if (pref['vegan'] == true) 'Vegan',
                if (pref['vegetarian'] == true) 'Vejetaryen',
                if (pref['halalOnly'] == true) 'Helal',
                if (pref['glutenFree'] == true) 'Glutensiz',
                if (pref['lactoseFree'] == true) 'Laktozsuz',
              ].join(' · ')),
            ));
          }),
          const SizedBox(height: 12),
          const Text('Tercihlerini ekle', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          TextField(controller: _minBudget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'En düşük bütçe (TL)')),
          TextField(controller: _maxBudget, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'En yüksek bütçe (TL)')),
          TextField(controller: _cuisines, decoration: const InputDecoration(labelText: 'Sevilen mutfaklar (virgülle ayır)')),
          TextField(controller: _mealTypes, decoration: const InputDecoration(labelText: 'Öğün türü (virgülle ayır)')),
          TextField(controller: _disliked, decoration: const InputDecoration(labelText: 'İstenmeyen malzemeler (virgülle ayır)')),
          TextField(controller: _allergens, decoration: const InputDecoration(labelText: 'Alerjenler (virgülle ayır)')),
          SwitchListTile(value: _vegetarian, onChanged: (v) => setState(() => _vegetarian = v), title: const Text('Vejetaryen')),
          SwitchListTile(value: _vegan, onChanged: (v) => setState(() => _vegan = v), title: const Text('Vegan')),
          SwitchListTile(value: _halal, onChanged: (v) => setState(() => _halal = v), title: const Text('Helal tercih')),
          SwitchListTile(value: _glutenFree, onChanged: (v) => setState(() => _glutenFree = v), title: const Text('Glutensiz')),
          SwitchListTile(value: _lactoseFree, onChanged: (v) => setState(() => _lactoseFree = v), title: const Text('Laktozsuz')),
          CheckboxListTile(
            value: _healthDataConsent,
            onChanged: (value) => setState(() => _healthDataConsent = value ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Alerjen veya sağlıkla ilgili beslenme kısıtı girersem bunun sağlık verisi niteliği taşıyabileceğini ve bu gruptaki üyelerle paylaşılacağını anladım; açık rıza veriyorum.'),
          ),
          FilledButton(onPressed: _loading || group['status'] != 'OPEN' ? null : _savePreferences, child: const Text('Tercihlerimi kaydet')),
          const SizedBox(height: 8),
          FilledButton(onPressed: _loading || group['status'] != 'OPEN' ? null : _recommend, child: const Text('Ortak önerileri oluştur')),
          const SizedBox(height: 12),
          if (candidates.isNotEmpty) const Text('Ortak öneriler ve oylama', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          ...candidates.map((candidate) {
            final meal = candidate['meal'] as Map?;
            final restaurant = candidate['restaurant'] as Map?;
            return Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(meal?['name']?.toString() ?? 'Menü seçeneği', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${restaurant?['name'] ?? ''} · ${meal?['price'] ?? ''} ${meal?['currency'] ?? 'TRY'}'),
                Text('${candidate['voteCount'] ?? 0} oy · Uyum ${candidate['compatibilityScore'] ?? 0}'),
                if (group['status'] == 'VOTING')
                  OutlinedButton(onPressed: _loading ? null : () => _vote(candidate['id'].toString()), child: const Text('Bu seçeneğe oy ver')),
              ]),
            ));
          }),
          if (group['status'] == 'VOTING' && members.any((m) => m['role'] == 'OWNER' && m['userId'] == widget.api.controller.session?.user.id))
            FilledButton(onPressed: _loading ? null : _close, child: const Text('Oylamayı bitir ve sonucu belirle')),
          if (group['status'] == 'COMPLETED') Text('Karar tamamlandı. Kazanan seçenek: ${group['winnerCandidateId'] ?? '—'}'),
          if (!members.any((m) => m['role'] == 'OWNER' && m['userId'] == widget.api.controller.session?.user.id))
            OutlinedButton(onPressed: _loading ? null : _leave, child: const Text('Gruptan ayrıl')),
          OutlinedButton(onPressed: _loading ? null : () => setState(() => _group = null), child: const Text('Gruplarıma dön')),
        ],
      ],
    );
  }
}
