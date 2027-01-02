import 'package:flutter/material.dart';

import 'auth/auth_session_controller.dart';
import 'services/app_api.dart';
import 'services/management_api.dart';
import 'widgets/monetization_hub.dart';
import 'widgets/operating_hours_editor.dart';

class ManagementApp extends StatefulWidget {
  const ManagementApp({
    super.key,
    required this.controller,
    required this.isAdmin,
  });

  final AuthSessionController controller;
  final bool isAdmin;

  @override
  State<ManagementApp> createState() => _ManagementAppState();
}

class _ManagementAppState extends State<ManagementApp> {
  late final AppApi _appApi = AppApi(widget.controller);
  late final ManagementApi _managementApi = ManagementApi(widget.controller);

  @override
  void dispose() {
    _managementApi.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF6B35),
          brightness: Brightness.dark,
        ),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
      home: Scaffold(
        appBar: AppBar(
          title: Text(widget.isAdmin ? 'Decidoo Admin' : 'Restoran Yönetimi'),
          actions: [
            Semantics(
              label: 'Çıkış yap',
              button: true,
              child: IconButton(
                tooltip: 'Çıkış yap',
                onPressed: widget.controller.logout,
                icon: const Icon(Icons.logout),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: widget.isAdmin
              ? _AdminPanel(api: _managementApi)
              : _OwnerPanel(appApi: _appApi, api: _managementApi),
        ),
      ),
    );
  }
}

class _AdminPanel extends StatefulWidget {
  const _AdminPanel({required this.api});
  final ManagementApi api;

  @override
  State<_AdminPanel> createState() => _AdminPanelState();
}

class _AdminPanelState extends State<_AdminPanel> {
  late Future<Map<String, dynamic>> _dashboard = widget.api.adminDashboard();
  late Future<List<Map<String, dynamic>>> _restaurants =
      widget.api.adminRestaurants();

  Future<void> _reload() async {
    setState(() {
      _dashboard = widget.api.adminDashboard();
      _restaurants = widget.api.adminRestaurants();
    });
    await Future.wait([_dashboard, _restaurants]);
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Operasyon özeti',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 16),
          FutureBuilder<Map<String, dynamic>>(
            future: _dashboard,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const _LoadingCard();
              final data = snapshot.data!;
              final totals = data['totals'] as Map<String, dynamic>? ?? const {};
              final growth = data['growth30d'] as Map<String, dynamic>? ?? const {};
              final rates = data['rates'] as Map<String, dynamic>? ?? const {};
              final metrics = <(String, String, IconData)>[
                ('Kullanıcı', '${totals['users'] ?? 0}', Icons.people_alt_outlined),
                ('Aktif restoran', '${totals['activeRestaurants'] ?? 0}', Icons.storefront_outlined),
                ('Yemek', '${totals['availableMeals'] ?? 0}', Icons.restaurant_menu),
                ('Öneri', '${totals['recommendations'] ?? 0}', Icons.auto_awesome),
                ('Favori', '${totals['favorites'] ?? 0}', Icons.favorite_outline),
                ('30g yeni kullanıcı', '${growth['users'] ?? 0}', Icons.trending_up),
                ('30g yeni restoran', '${growth['restaurants'] ?? 0}', Icons.add_business),
                (
                  'Etkileşim',
                  '${(((rates['recommendationEngagement'] as num?) ?? 0) * 100).toStringAsFixed(1)}%',
                  Icons.insights,
                ),
              ];
              return LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 900
                      ? 4
                      : constraints.maxWidth >= 560
                          ? 2
                          : 1;
                  return GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: columns == 1 ? 3.1 : 1.7,
                    children: metrics
                        .map(
                          (metric) => _MetricCard(
                            label: metric.$1,
                            value: metric.$2,
                            icon: metric.$3,
                          ),
                        )
                        .toList(),
                  );
                },
              );
            },
          ),
          const SizedBox(height: 26),
          const Text(
            'Onay bekleyen restoranlar',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 14),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _restaurants,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const _LoadingCard();
              final items = snapshot.data!;
              if (items.isEmpty) {
                return const _MessageCard('Onay bekleyen restoran yok.');
              }
              return Column(
                children: items.map((restaurant) {
                  final id = restaurant['id'].toString();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            restaurant['name']?.toString() ?? 'Restoran',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${restaurant['city'] ?? ''} · ${restaurant['addressLine'] ?? ''}',
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              FilledButton.icon(
                                onPressed: () async {
                                  await widget.api.moderateRestaurant(id, 'ACTIVE');
                                  await _reload();
                                },
                                icon: const Icon(Icons.check),
                                label: const Text('ONAYLA'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await widget.api.moderateRestaurant(id, 'REJECTED');
                                  await _reload();
                                },
                                icon: const Icon(Icons.close),
                                label: const Text('REDDET'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OwnerPanel extends StatefulWidget {
  const _OwnerPanel({required this.appApi, required this.api});
  final AppApi appApi;
  final ManagementApi api;

  @override
  State<_OwnerPanel> createState() => _OwnerPanelState();
}

class _OwnerPanelState extends State<_OwnerPanel> {
  late Future<List<Map<String, dynamic>>> _future =
      widget.api.ownerRestaurants();

  void _reload() => setState(() => _future = widget.api.ownerRestaurants());

  Future<void> _showCreateRestaurant() async {
    final name = TextEditingController();
    final address = TextEditingController();
    final city = TextEditingController();
    final latitude = TextEditingController();
    final longitude = TextEditingController();
    final created = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restoran ekle'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'Restoran adı'),
              ),
              TextField(
                controller: address,
                decoration: const InputDecoration(labelText: 'Adres'),
              ),
              TextField(
                controller: city,
                decoration: const InputDecoration(labelText: 'Şehir'),
              ),
              TextField(
                controller: latitude,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: true,
                ),
                decoration: const InputDecoration(labelText: 'Enlem (latitude)'),
              ),
              TextField(
                controller: longitude,
                keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                decoration: const InputDecoration(labelText: 'Boylam (longitude)'),
              ),
              const Text('Restoranın gerçek koordinatlarını girin.'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              final lat = double.tryParse(latitude.text.replaceAll(',', '.'));
              final lon = double.tryParse(longitude.text.replaceAll(',', '.'));
              if (name.text.trim().length < 2 ||
                  address.text.trim().length < 5 ||
                  city.text.trim().length < 2 ||
                  lat == null ||
                  lon == null ||
                  lat < -90 ||
                  lat > 90 ||
                  lon < -180 ||
                  lon > 180) {
                return;
              }
              await widget.appApi.createRestaurant(
                name: name.text.trim(),
                addressLine: address.text.trim(),
                city: city.text.trim(),
                latitude: lat,
                longitude: lon,
              );
              if (context.mounted) Navigator.pop(context, true);
            },
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    name.dispose();
    address.dispose();
    city.dispose();
    latitude.dispose();
    longitude.dispose();
    if (created == true && mounted) _reload();
  }

  Future<void> _showCategoryDialog(String restaurantId) async {
    final name = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Menü kategorisi ekle'),
        content: TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Kategori adı'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () async {
              if (name.text.trim().isEmpty) return;
              await widget.api.createCategory(
                restaurantId: restaurantId,
                name: name.text.trim(),
              );
              if (context.mounted) Navigator.pop(context, true);
            },
            child: const Text('Ekle'),
          ),
        ],
      ),
    );
    name.dispose();
    if (saved == true && mounted) _reload();
  }

  Future<void> _showMealDialog(
    String restaurantId,
    List<Map<String, dynamic>> categories,
    String currency,
  ) async {
    final name = TextEditingController();
    final price = TextEditingController();
    final description = TextEditingController();
    final imageUrl = TextEditingController();
    final cuisine = TextEditingController();
    final mealType = TextEditingController();
    final ingredients = TextEditingController();
    final allergens = TextEditingController();
    final tags = TextEditingController();
    var isVegetarian = false;
    var isVegan = false;
    var isGlutenFree = false;
    var isHalal = false;
    String? categoryId =
        categories.isEmpty ? null : categories.first['id']?.toString();

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Yemek ekle'),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Yemek adı'),
                  ),
                  TextField(
                    controller: price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(labelText: 'Fiyat ($currency)'),
                  ),
                  TextField(
                    controller: description,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Açıklama'),
                  ),
                  TextField(
                    controller: imageUrl,
                    decoration: const InputDecoration(
                      labelText: 'Fotoğraf bağlantısı (URL)',
                    ),
                  ),
                  TextField(
                    controller: cuisine,
                    decoration: const InputDecoration(labelText: 'Mutfak türü'),
                  ),
                  TextField(
                    controller: mealType,
                    decoration: const InputDecoration(
                      labelText: 'Öğün türü (kahvaltı, öğle, akşam...)',
                    ),
                  ),
                  TextField(
                    controller: ingredients,
                    decoration: const InputDecoration(
                      labelText: 'İçindekiler (virgülle ayırın)',
                    ),
                  ),
                  TextField(
                    controller: allergens,
                    decoration: const InputDecoration(
                      labelText: 'Alerjenler (virgülle ayırın)',
                    ),
                  ),
                  TextField(
                    controller: tags,
                    decoration: const InputDecoration(
                      labelText: 'Etiketler (virgülle ayırın)',
                    ),
                  ),
                  if (categories.isNotEmpty)
                    DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      decoration:
                          const InputDecoration(labelText: 'Kategori'),
                      items: categories
                          .map(
                            (item) => DropdownMenuItem(
                              value: item['id'].toString(),
                              child: Text(
                                item['name']?.toString() ?? 'Kategori',
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (value) =>
                          setDialogState(() => categoryId = value),
                    ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vejetaryen'),
                    value: isVegetarian,
                    onChanged: (value) => setDialogState(
                      () => isVegetarian = value ?? false,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Vegan'),
                    value: isVegan,
                    onChanged: (value) => setDialogState(
                      () => isVegan = value ?? false,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Glutensiz'),
                    value: isGlutenFree,
                    onChanged: (value) => setDialogState(
                      () => isGlutenFree = value ?? false,
                    ),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Helal'),
                    value: isHalal,
                    onChanged: (value) => setDialogState(
                      () => isHalal = value ?? false,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () async {
                final parsedPrice =
                    double.tryParse(price.text.replaceAll(',', '.'));
                final image = imageUrl.text.trim();
                final parsedImage = image.isEmpty ? null : Uri.tryParse(image);
                if (name.text.trim().length < 2 ||
                    parsedPrice == null ||
                    parsedPrice <= 0 ||
                    (image.isNotEmpty &&
                        (parsedImage == null ||
                            !parsedImage.hasScheme ||
                            parsedImage.host.isEmpty))) {
                  return;
                }

                List<String> splitValues(String value) => value
                    .split(',')
                    .map((item) => item.trim())
                    .where((item) => item.isNotEmpty)
                    .toSet()
                    .toList();

                await widget.api.createMeal(
                  restaurantId: restaurantId,
                  categoryId: categoryId,
                  name: name.text.trim(),
                  price: parsedPrice,
                  currency: currency,
                  description: description.text.trim().isEmpty
                      ? null
                      : description.text.trim(),
                  imageUrl: image.isEmpty ? null : image,
                  cuisine:
                      cuisine.text.trim().isEmpty ? null : cuisine.text.trim(),
                  mealType: mealType.text.trim().isEmpty
                      ? null
                      : mealType.text.trim(),
                  ingredients: splitValues(ingredients.text),
                  allergens: splitValues(allergens.text),
                  tags: splitValues(tags.text),
                  isVegetarian: isVegetarian,
                  isVegan: isVegan,
                  isGlutenFree: isGlutenFree,
                  isHalal: isHalal,
                );
                if (context.mounted) Navigator.pop(context, true);
              },
              child: const Text('Ekle'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    price.dispose();
    description.dispose();
    imageUrl.dispose();
    cuisine.dispose();
    mealType.dispose();
    ingredients.dispose();
    allergens.dispose();
    tags.dispose();
    if (saved == true && mounted) _reload();
  }

  Future<void> _showOperatingHours(
    String restaurantId,
    List<Map<String, dynamic>> initialHours,
  ) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => OperatingHoursEditor(
        api: widget.api,
        restaurantId: restaurantId,
        initialHours: initialHours,
      ),
    );
    if (saved == true && mounted) _reload();
  }

  void _openMonetization(
    String restaurantId,
    String currency,
    String countryCode,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MonetizationHub(
          api: widget.api,
          restaurantId: restaurantId,
          currency: currency,
          countryCode: countryCode,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        _reload();
        await _future;
      },
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          FilledButton.icon(
            onPressed: _showCreateRestaurant,
            icon: const Icon(Icons.add_business),
            label: const Text('RESTORAN EKLE'),
          ),
          const SizedBox(height: 18),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const _LoadingCard();
              final items = snapshot.data!;
              if (items.isEmpty) {
                return const _MessageCard('Henüz restoran eklenmemiş.');
              }
              return Column(
                children: items.map((restaurant) {
                  final id = restaurant['id'].toString();
                  final status = restaurant['status']?.toString() ?? 'DRAFT';
                  final currency = restaurant['currency']?.toString() ?? 'TRY';
                  final countryCode =
                      restaurant['countryCode']?.toString() ?? 'TR';
                  final categories =
                      (restaurant['categories'] as List? ?? const [])
                          .cast<Map<String, dynamic>>();
                  final meals = (restaurant['meals'] as List? ?? const [])
                      .cast<Map<String, dynamic>>();
                  final operatingHours =
                      (restaurant['operatingHours'] as List? ?? const [])
                          .cast<Map<String, dynamic>>();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: ExpansionTile(
                      title: Text(
                        restaurant['name']?.toString() ?? 'Restoran',
                      ),
                      subtitle: Text(
                        'Durum: $status · ${meals.length} yemek · $currency',
                      ),
                      childrenPadding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () =>
                                  _openMonetization(id, currency, countryCode),
                              icon: const Icon(Icons.payments_outlined),
                              label: const Text('GELİR MERKEZİ'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => _showCategoryDialog(id),
                              icon: const Icon(Icons.category_outlined),
                              label: const Text('Kategori ekle'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showMealDialog(id, categories, currency),
                              icon: const Icon(Icons.add),
                              label: const Text('Yemek ekle'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _showOperatingHours(id, operatingHours),
                              icon: const Icon(Icons.schedule_outlined),
                              label: const Text('Çalışma saatleri'),
                            ),
                            if (status == 'DRAFT' || status == 'REJECTED')
                              TextButton(
                                onPressed: () async {
                                  await widget.appApi.submitRestaurant(id);
                                  if (mounted) _reload();
                                },
                                child: const Text('Onaya gönder'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (categories.isNotEmpty)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: categories
                                  .map(
                                    (category) => Chip(
                                      label: Text(
                                        category['name']?.toString() ??
                                            'Kategori',
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ),
                        if (meals.isEmpty)
                          const _MessageCard(
                            'Bu restoranda henüz yemek yok.',
                          )
                        else
                          ...meals.map((meal) {
                            final available = meal['isAvailable'] == true;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: const CircleAvatar(
                                child: Icon(Icons.restaurant),
                              ),
                              title: Text(
                                meal['name']?.toString() ?? 'Yemek',
                              ),
                              subtitle: Text(
                                '${meal['price'] ?? '-'} $currency',
                              ),
                              trailing: Switch(
                                value: available,
                                onChanged: (value) async {
                                  await widget.api.updateMeal(
                                    mealId: meal['id'].toString(),
                                    isAvailable: value,
                                  );
                                  if (mounted) _reload();
                                },
                              ),
                            );
                          }),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(child: Icon(icon)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      label,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => const Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(child: CircularProgressIndicator()),
        ),
      );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message),
        ),
      );
}
