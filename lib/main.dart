import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'auth_pages.dart';
import 'auth_service.dart';

void main() {
  runApp(const AtlasApp());
}

class AtlasApp extends StatelessWidget {
  const AtlasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'اطلس جامع مالای‌شیخ',
      theme: ThemeData(
        primaryColor: const Color(0xFF145A32),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF145A32),
        ),
        fontFamily: 'Arial',
        useMaterial3: true,
      ),
      home: const AuthGate(home: HomePage()),
    );
  }
}




class HomePage extends StatelessWidget {
  const HomePage({super.key});

  void openPage(BuildContext context, String title) {
    Widget? page;

    switch (title) {
      case 'ثبت کسب‌وکار':
        page = BusinessFormPage();
        break;
      case 'جست‌وجوی مشاغل':
        page = BusinessSearchPage();
        break;
      case 'مدیریت اطلاعات من':
        page = MyProfilePage();
        break;
      case 'جویای کار هستم':
        page = const JobSeekerMenuPage();
        break;
      case 'نیروی کار می‌خواهم':
        page = const JobRequestPage();
        break;
      case 'بازار محلی':
        page = const MarketHomePage();
        break;
    }

    if (page != null) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => page!),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$title؛ این بخش در حال آماده‌سازی است.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    const navy = Color(0xFF17324D);
    const green = Color(0xFF246B50);
    const gold = Color(0xFFC69A42);

    final items = <Map<String, dynamic>>[
      {'title': 'ثبت کسب‌وکار', 'icon': Icons.add_business, 'color': Color(0xFFDCEDE3)},
      {'title': 'جست‌وجوی مشاغل', 'icon': Icons.search, 'color': Color(0xFFDDE8F5)},
      {'title': 'جویای کار هستم', 'icon': Icons.person_search, 'color': Color(0xFFF9EBD5)},
      {'title': 'نیروی کار می‌خواهم', 'icon': Icons.groups, 'color': Color(0xFFECE3F4)},
      {'title': 'بانک اطلاعات افراد و مشاغل', 'icon': Icons.people_alt, 'color': Color(0xFFDCEEEE)},
      {'title': 'بازار محلی', 'icon': Icons.storefront, 'color': Color(0xFFF7E4DE)},
      {'title': 'خدمات و امکانات روستا', 'icon': Icons.home_work, 'color': Color(0xFFEAEBD9)},
      {'title': 'مشارکت و پیشنهادهای مردمی', 'icon': Icons.volunteer_activism, 'color': Color(0xFFF1E2E9)},
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F3),
        appBar: AppBar(
          toolbarHeight: 44,
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
          title: const Text(
            'اطلس روستا',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          centerTitle: true,
          leadingWidth: 48,
          leading: IconButton(
            tooltip: 'خروج از حساب کاربری',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('خروج از حساب'),
                  content: const Text('آیا می‌خواهید از حساب کاربری خارج شوید؟'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('انصراف'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('خروج'),
                    ),
                  ],
                ),
              );

              if (confirmed == true) {
                try {
                  await AuthService.logout();
                } catch (_) {
                  // توکن در AuthService پاک می‌شود؛ خروج محلی ادامه می‌یابد.
                } finally {
                  authLogoutNotifier.value++;
                }
              }
            },
          ),
          actions: [
            IconButton(
              tooltip: 'پنل مدیریت',
              icon: const Icon(Icons.admin_panel_settings_outlined),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => AdminLoginPage()),
                );
              },
            ),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final cardHeight =
                  ((constraints.maxHeight - 235) / 4).clamp(68.0, 88.0);

              return ListView(
                padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE8E5DC)),
                    ),
                    child: Row(
                      children: [
                        Image.asset(
                          'assets/images/atlas_roosta_logo.png',
                          width: 84,
                          height: 84,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'اطلس مشاغل روستای مالای شیخ (گینگ‌لیک)',
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w900,
                                  color: navy,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'شناخت ظرفیت‌ها، شکوفایی توانمندی‌ها و گسترش فرصت‌ها',
                                maxLines: 2,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: green,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 21),

                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 7,
                      mainAxisSpacing: 7,
                      mainAxisExtent: cardHeight,
                    ),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final color = item['color'] as Color;

                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 450 + index * 65),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, (1 - value) * 14),
                              child: child,
                            ),
                          );
                        },
                        child: Material(
                        color: color,
                        borderRadius: BorderRadius.circular(13),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(13),
                          onTap: () => openPage(
                            context,
                            item['title'] as String,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(
                                color: const Color(0xFFD9DED8),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  item['icon'] as IconData,
                                  size: 29,
                                  color: navy,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    item['title'] as String,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      height: 1.25,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF263746),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 21),

                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [navy, Color(0xFF285B50)],
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.campaign_outlined,
                          color: Color(0xFFFFD780),
                          size: 27,
                        ),
                        SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'ویترین کسب‌وکارهای روستا',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'معرفی کسب‌وکارها و تولیدات محلی',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_back_ios_new,
                          color: Color(0xFFFFD780),
                          size: 15,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 5),

                  OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'جست‌وجو در اطلس‌های دیگر در حال آماده‌سازی است.',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.public, size: 19),
                    label: const Text('جست‌وجو در اطلس‌های دیگر', style: TextStyle(fontSize: 14)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: navy,
                      side: const BorderSide(color: gold),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      minimumSize: const Size.fromHeight(34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(11),
                      ),
                    ),
                  ),

                  const SizedBox(height: 3),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => openPage(
                            context,
                            'مدیریت اطلاعات من',
                          ),
                          icon: const Icon(
                            Icons.account_circle_outlined,
                            size: 18,
                          ),
                          label: const Text(
                            'مدیریت اطلاعات من',
                            style: TextStyle(fontSize: 14),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: green,
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            minimumSize: const Size.fromHeight(34),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}


class BusinessFormPage extends StatefulWidget {
  const BusinessFormPage({super.key});

  @override
  State<BusinessFormPage> createState() => _BusinessFormPageState();
}

class _BusinessFormPageState extends State<BusinessFormPage> {
  final nameController = TextEditingController();
  final addressController = TextEditingController();
  final descriptionController = TextEditingController();
  final customSubcategoryController = TextEditingController();

  static const String serverUrl = 'http://127.0.0.1:5000';

  List<dynamic> categories = [];
  int? selectedCategoryId;
  int? selectedSubcategoryId;
  bool categoriesLoading = true;
  bool allowPhone = false;
  bool isLoading = false;

  Map<String, dynamic>? get selectedCategoryData {
    for (final item in categories) {
      if (item is Map &&
          item['id'].toString() == selectedCategoryId.toString()) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  List<dynamic> get selectedSubcategories {
    final parent = selectedCategoryData;
    if (parent == null || parent['subcategories'] is! List) return [];
    return parent['subcategories'] as List<dynamic>;
  }

  Map<String, dynamic>? get selectedSubcategoryData {
    for (final item in selectedSubcategories) {
      if (item is Map &&
          item['id'].toString() == selectedSubcategoryId.toString()) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  Future<void> loadCategories() async {
    try {
      final response = await http
          .get(Uri.parse('$serverUrl/business-categories'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('خطا در دریافت رسته‌ها: ${response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (!mounted) return;

      setState(() {
        categories = data is List ? data : [];
        categoriesLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => categoriesLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('دریافت فهرست رسته‌ها ناموفق بود: $e')),
      );
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    addressController.dispose();
    descriptionController.dispose();
    customSubcategoryController.dispose();
    super.dispose();
  }

  Widget inputField(
    String title,
    TextEditingController controller, {
    int lines = 1,
    TextInputType type = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        maxLines: lines,
        keyboardType: type,
        decoration: InputDecoration(
          labelText: title,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
      ),
    );
  }

  Future<void> submitForm() async {
    final parent = selectedCategoryData;
    final child = selectedSubcategoryData;
    final isOther = child?['code'] == 'other';

    if (nameController.text.trim().isEmpty ||
        parent == null ||
        child == null ||
        (isOther && customSubcategoryController.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'نام کسب‌وکار، رسته و زیرشاخه را مشخص کنید. برای سایر موارد عنوان دلخواه را بنویسید.',
          ),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('نشست کاربری معتبر نیست؛ دوباره وارد شوید.');
      }

      final response = await http.post(
        Uri.parse('$serverUrl/businesses'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'name': nameController.text.trim(),
          'category': parent['name'],
          'category_id': parent['id'],
          'subcategory_id': child['id'],
          'custom_subcategory_name':
              isOther ? customSubcategoryController.text.trim() : null,
          'address': addressController.text.trim(),
          'description': descriptionController.text.trim(),
          'allow_phone': allowPhone,
        }),
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 201) {
        final result = jsonDecode(response.body);
        await showDialog(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('ثبت موفق'),
            content: Text(
              'درخواست شما با شماره ${result['id']} ثبت شد و منتظر تأیید مدیر است.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('متوجه شدم'),
              ),
            ],
          ),
        );

        if (!mounted) return;
        Navigator.pop(context);
      } else {
        String message =
            'ثبت ناموفق بود. کد خطا: ${response.statusCode}';
        try {
          final body = jsonDecode(response.body);
          if (body is Map && body['error'] != null) {
            message = body['error'].toString();
          }
        } catch (_) {}

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F4),
        appBar: AppBar(
          title: const Text(
            'ثبت کسب‌وکار',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF145A32),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'اطلاعات کسب‌وکار خود را وارد کنید',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              'اطلاعات صاحب کسب‌وکار از پروفایل حساب کاربری شما دریافت می‌شود.',
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 18),
            inputField('نام کسب‌وکار', nameController),

            if (categoriesLoading)
              const Center(child: CircularProgressIndicator())
            else if (categories.isEmpty)
              Column(
                children: [
                  const Text('فهرست رسته‌ها دریافت نشد.'),
                  TextButton(
                    onPressed: loadCategories,
                    child: const Text('تلاش دوباره'),
                  ),
                ],
              )
            else ...[
              DropdownButtonFormField<int>(
                value: selectedCategoryId,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: '۱. انتخاب رسته اصلی',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                ),
                items: categories.map((item) {
                  final map = Map<String, dynamic>.from(item);
                  return DropdownMenuItem<int>(
                    value: int.tryParse(map['id'].toString()),
                    child: Text(map['name'].toString()),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedCategoryId = value;
                    selectedSubcategoryId = null;
                    customSubcategoryController.clear();
                  });
                },
              ),
              const SizedBox(height: 14),
              if (selectedCategoryId != null)
                DropdownButtonFormField<int>(
                  value: selectedSubcategoryId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: '۲. انتخاب زیرشاخه',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  items: selectedSubcategories.map((item) {
                    final map = Map<String, dynamic>.from(item);
                    return DropdownMenuItem<int>(
                      value: int.tryParse(map['id'].toString()),
                      child: Text(map['name'].toString()),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedSubcategoryId = value;
                      if (selectedSubcategoryData?['code'] != 'other') {
                        customSubcategoryController.clear();
                      }
                    });
                  },
                ),
              if (selectedSubcategoryData?['code'] == 'other') ...[
                const SizedBox(height: 14),
                inputField(
                  'عنوان شغل یا تخصص خود را بنویسید',
                  customSubcategoryController,
                ),
              ],
            ],

            const SizedBox(height: 14),
            inputField('نشانی کسب‌وکار', addressController),
            inputField(
              'توضیحات و خدمات کسب‌وکار',
              descriptionController,
              lines: 4,
            ),
            CheckboxListTile(
              value: allowPhone,
              onChanged: (value) {
                setState(() => allowPhone = value ?? false);
              },
              title: const Text('با نمایش عمومی شماره تماس خود موافقم.'),
              controlAffinity: ListTileControlAffinity.leading,
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed:
                    isLoading || categoriesLoading ? null : submitForm,
                icon: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(
                  isLoading
                      ? 'در حال ارسال اطلاعات...'
                      : 'ثبت اطلاعات کسب‌وکار',
                  style: const TextStyle(fontSize: 17),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF145A32),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AdminLoginPage extends StatefulWidget {
  const AdminLoginPage({super.key});

  @override
  State<AdminLoginPage> createState() => _AdminLoginPageState();
}

class _AdminLoginPageState extends State<AdminLoginPage> {
  final tokenController = TextEditingController();
  bool loading = false;
  String? error;

  static const serverUrl = 'http://127.0.0.1:5000';

  @override
  void dispose() {
    tokenController.dispose();
    super.dispose();
  }

  Future<void> login() async {
    final token = tokenController.text.trim();

    if (token.isEmpty) {
      setState(() => error = 'کلید مدیر را وارد کنید.');
      return;
    }

    setState(() {
      loading = true;
      error = null;
    });

    try {
      final response = await http.get(
        Uri.parse('$serverUrl/admin/businesses/pending'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 15));

      if (!mounted) return;

      if (response.statusCode == 200) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => AdminPanelPage(token: token),
          ),
        );
      } else if (response.statusCode == 401) {
        setState(() => error = 'کلید مدیر صحیح نیست.');
      } else {
        setState(() => error = 'خطای سرور: ${response.statusCode}');
      }
    } catch (_) {
      if (mounted) {
        setState(() => error = 'ارتباط با سرور برقرار نشد.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('ورود مدیر'),
          backgroundColor: const Color(0xFF145A32),
          foregroundColor: Colors.white,
        ),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.admin_panel_settings,
                size: 75,
                color: Color(0xFF145A32),
              ),
              const SizedBox(height: 20),
              const Text(
                'ورود به پنل مدیریت اطلس',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: tokenController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'کلید محرمانه مدیر',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: loading ? null : login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF145A32),
                    foregroundColor: Colors.white,
                  ),
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('ورود به پنل مدیریت'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AdminPanelPage extends StatefulWidget {
  final String token;
  const AdminPanelPage({super.key, required this.token});

  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> {
  final String serverUrl = 'http://127.0.0.1:5000';
  final TextEditingController searchController = TextEditingController();

  Map<String, dynamic> stats = {};
  List<dynamic> businesses = [];
  bool loading = false;
  String status = 'all';
  String query = '';
  String? dateFrom;
  String? dateTo;
  String error = '';

  Map<String, String> get headers => {
    'Authorization': 'Bearer ${widget.token}',
    'Content-Type': 'application/json',
  };

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final statsResponse = await http.get(
        Uri.parse('$serverUrl/admin/stats'),
        headers: headers,
      );

      final params = <String, String>{'status': status};
      if (query.trim().isNotEmpty) params['q'] = query.trim();
      if (dateFrom != null) params['from'] = dateFrom!;
      if (dateTo != null) params['to'] = dateTo!;

      final uri = Uri.parse('$serverUrl/admin/businesses')
          .replace(queryParameters: params);

      final listResponse = await http.get(uri, headers: headers);

      if (statsResponse.statusCode != 200 ||
          listResponse.statusCode != 200) {
        throw Exception('خطا در دریافت اطلاعات از سرور');
      }

      if (!mounted) return;
      setState(() {
        stats = jsonDecode(statsResponse.body);
        businesses = jsonDecode(listResponse.body) as List<dynamic>;
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> performAction(
      String action, int id, String message) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأیید عملیات'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      late http.Response response;
      final url = '$serverUrl/admin/businesses/$id';

      if (action == 'delete') {
        response = await http.delete(Uri.parse(url), headers: headers);
      } else {
        response = await http.post(
          Uri.parse('$url/$action'),
          headers: headers,
        );
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('عملیات انجام نشد: ${response.body}');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عملیات با موفقیت انجام شد')),
      );
      loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  Future<void> editBusiness(Map<String, dynamic> item) async {
    final name = TextEditingController(text: '${item['name'] ?? ''}');
    final owner = TextEditingController(text: '${item['owner'] ?? ''}');
    final phone = TextEditingController(text: '${item['phone'] ?? ''}');
    final category =
        TextEditingController(text: '${item['category'] ?? ''}');
    final address =
        TextEditingController(text: '${item['address'] ?? ''}');
    final description =
        TextEditingController(text: '${item['description'] ?? ''}');
    bool allowPhone = item['allow_phone'] == 1 ||
        item['allow_phone'] == true;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('ویرایش اطلاعات'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _editField(name, 'نام کسب‌وکار'),
                _editField(owner, 'نام مالک'),
                _editField(phone, 'شماره تماس'),
                _editField(category, 'دسته‌بندی'),
                _editField(address, 'نشانی'),
                _editField(description, 'توضیحات', lines: 3),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('اجازه نمایش شماره تماس'),
                  value: allowPhone,
                  onChanged: (v) =>
                      setDialogState(() => allowPhone = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('ذخیره'),
            ),
          ],
        ),
      ),
    );

    if (result != true) return;

    try {
      final response = await http.put(
        Uri.parse('$serverUrl/admin/businesses/${item['id']}'),
        headers: headers,
        body: jsonEncode({
          'name': name.text,
          'owner': owner.text,
          'phone': phone.text,
          'category': category.text,
          'address': address.text,
          'description': description.text,
          'allow_phone': allowPhone ? 1 : 0,
        }),
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(response.body);
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اطلاعات ویرایش شد')),
      );
      loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در ویرایش: $e')),
      );
    }
  }

  Widget _editField(
      TextEditingController controller, String label,
      {int lines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        maxLines: lines,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  Future<void> chooseDate(bool isStart) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: isStart ? 'از تاریخ' : 'تا تاریخ',
    );

    if (selected == null) return;

    final value =
        '${selected.year.toString().padLeft(4, '0')}-'
        '${selected.month.toString().padLeft(2, '0')}-'
        '${selected.day.toString().padLeft(2, '0')}';

    setState(() {
      if (isStart) {
        dateFrom = value;
      } else {
        dateTo = value;
      }
    });
    loadData();
  }

  Widget statCard(String title, String key) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Text(
              '${stats[key] ?? 0}',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
            ),
            const SizedBox(height: 5),
            Text(title, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  String statusLabel(dynamic value) {
    switch ('$value') {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأیید شده';
      case 'rejected':
        return 'رد شده';
      case 'deleted':
        return 'حذف شده';
      default:
        return '$value';
    }
  }

  Widget businessCard(Map<String, dynamic> item) {
    final id = item['id'] as int;
    final currentStatus = '${item['status'] ?? 'pending'}';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item['name'] ?? 'بدون نام'}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 7),
            Text('مالک: ${item['owner'] ?? '-'}'),
            Text('دسته: ${item['category'] ?? '-'}'),
            Text('تماس: ${item['phone'] ?? '-'}'),
            Text('نشانی: ${item['address'] ?? '-'}'),
            Text('وضعیت: ${statusLabel(currentStatus)}'),
            if ('${item['created_at'] ?? ''}'.isNotEmpty)
              Text('تاریخ ثبت: ${item['created_at']}'),
            if ('${item['description'] ?? ''}'.isNotEmpty)
              Text('توضیحات: ${item['description']}'),
            const Divider(),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                IconButton(
                  tooltip: 'ویرایش',
                  onPressed: () => editBusiness(item),
                  icon: const Icon(Icons.edit, color: Colors.blue),
                ),
                if (currentStatus == 'pending')
                  IconButton(
                    tooltip: 'تأیید',
                    onPressed: () => performAction(
                        'approve', id, 'این کسب‌وکار تأیید شود؟'),
                    icon: const Icon(Icons.check_circle,
                        color: Colors.green),
                  ),
                if (currentStatus == 'pending')
                  IconButton(
                    tooltip: 'رد',
                    onPressed: () => performAction(
                        'reject', id, 'این کسب‌وکار رد شود؟'),
                    icon: const Icon(Icons.cancel, color: Colors.orange),
                  ),
                if (currentStatus != 'deleted')
                  IconButton(
                    tooltip: 'حذف',
                    onPressed: () => performAction(
                        'delete', id, 'این اطلاعات حذف شود؟'),
                    icon: const Icon(Icons.delete, color: Colors.red),
                  ),
                if (currentStatus == 'deleted')
                  IconButton(
                    tooltip: 'بازگردانی',
                    onPressed: () => performAction(
                        'restore', id, 'این اطلاعات بازگردانی شود؟'),
                    icon: const Icon(Icons.restore,
                        color: Colors.green),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت اطلس'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadData,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.25,
              children: [
                statCard('کل ثبت‌ها', 'total'),
                statCard('در انتظار', 'pending'),
                statCard('تأیید شده', 'approved'),
                statCard('رد شده', 'rejected'),
                statCard('حذف شده', 'deleted'),
                statCard('ثبت امروز', 'today'),
              ],
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.engineering),
                label: const Text('مدیریت تخصص‌های افراد'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminSkillsPage(token: widget.token),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.work_history),
                label: const Text('مدیریت کاریابی و درخواست‌های نیرو'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminJobsPage(token: widget.token),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.verified_user),
                label: const Text('مدیریت پروفایل کاربران'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminProfilesPage(token: widget.token),
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.store_moderator),
                label: const Text('مدیریت آگهی‌های بازار روستا'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AdminMarketAdsPage(token: widget.token),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'جست‌وجو در نام، مالک، تلفن یا دسته',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: () {
                    query = searchController.text;
                    loadData();
                  },
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (value) {
                query = value;
                loadData();
              },
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: status,
              decoration: const InputDecoration(
                labelText: 'وضعیت اطلاعات',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'all', child: Text('همه')),
                DropdownMenuItem(
                    value: 'pending', child: Text('در انتظار بررسی')),
                DropdownMenuItem(
                    value: 'approved', child: Text('تأیید شده')),
                DropdownMenuItem(
                    value: 'rejected', child: Text('رد شده')),
                DropdownMenuItem(
                    value: 'deleted', child: Text('حذف شده')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => status = value);
                loadData();
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => chooseDate(true),
                  icon: const Icon(Icons.calendar_today),
                  label: Text(dateFrom ?? 'از تاریخ'),
                ),
                OutlinedButton.icon(
                  onPressed: () => chooseDate(false),
                  icon: const Icon(Icons.calendar_month),
                  label: Text(dateTo ?? 'تا تاریخ'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      dateFrom = null;
                      dateTo = null;
                    });
                    loadData();
                  },
                  child: const Text('پاک‌کردن تاریخ'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (loading)
              const Center(child: CircularProgressIndicator()),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: Colors.red)),
            if (!loading && businesses.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('موردی پیدا نشد')),
              ),
            ...businesses.map(
              (item) => businessCard(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



class AdminSkillsPage extends StatefulWidget {
  final String token;

  const AdminSkillsPage({super.key, required this.token});

  @override
  State<AdminSkillsPage> createState() => _AdminSkillsPageState();
}

class _AdminSkillsPageState extends State<AdminSkillsPage> {
  final String serverUrl = 'http://127.0.0.1:5000';
  final TextEditingController searchController = TextEditingController();

  List<dynamic> skills = [];
  String status = 'pending';
  bool loading = false;
  String error = '';

  Map<String, String> get headers => {
    'Authorization': 'Bearer ${widget.token}',
    'Content-Type': 'application/json',
  };

  @override
  void initState() {
    super.initState();
    loadSkills();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadSkills() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final params = <String, String>{'status': status};
      if (searchController.text.trim().isNotEmpty) {
        params['q'] = searchController.text.trim();
      }

      final uri = Uri.parse('$serverUrl/admin/profile-skills')
          .replace(queryParameters: params);

      final response = await http.get(uri, headers: headers);

      if (response.statusCode != 200) {
        throw Exception('خطا در دریافت تخصص‌ها: ${response.body}');
      }

      if (!mounted) return;
      setState(() {
        skills = jsonDecode(response.body) as List<dynamic>;
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> performSkillAction(int id, String action) async {
    final actionText = action == 'approve' ? 'تأیید' : 'رد';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionText تخصص'),
        content: Text('آیا از $actionText این تخصص مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('بله'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/admin/profile-skills/$id/$action'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception(response.body);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تخصص با موفقیت $actionText شد')),
      );

      loadSkills();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  String statusLabel(String value) {
    switch (value) {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأیید شده';
      case 'rejected':
        return 'رد شده';
      default:
        return value;
    }
  }

  Widget skillCard(Map<String, dynamic> item) {
    final id = item['id'] as int;
    final currentStatus = '${item['status'] ?? ''}';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item['skill_name'] ?? '-'}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text('نام شخص: ${item['full_name'] ?? '-'}'),
            Text('شماره تماس: ${item['phone'] ?? '-'}'),
            Text('وضعیت: ${statusLabel(currentStatus)}'),
            if ('${item['description'] ?? ''}'.isNotEmpty)
              Text('توضیحات: ${item['description']}'),
            if (currentStatus == 'pending') ...[
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => performSkillAction(id, 'approve'),
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    label: const Text('تأیید'),
                  ),
                  TextButton.icon(
                    onPressed: () => performSkillAction(id, 'reject'),
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('رد'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت تخصص‌های افراد'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadSkills,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadSkills,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            TextField(
              controller: searchController,
              decoration: InputDecoration(
                labelText: 'جست‌وجوی نام شخص یا تخصص',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: loadSkills,
                  icon: const Icon(Icons.search),
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (_) => loadSkills(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: status,
              decoration: const InputDecoration(
                labelText: 'وضعیت تخصص‌ها',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('در انتظار بررسی'),
                ),
                DropdownMenuItem(
                  value: 'approved',
                  child: Text('تأیید شده'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('رد شده'),
                ),
                DropdownMenuItem(
                  value: 'all',
                  child: Text('همه تخصص‌ها'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => status = value);
                loadSkills();
              },
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator()),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: Colors.red)),
            if (!loading && error.isEmpty && skills.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('تخصصی پیدا نشد')),
              ),
            ...skills.map(
              (item) => skillCard(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class AdminJobsPage extends StatelessWidget {
  final String token;

  const AdminJobsPage({super.key, required this.token});

  @override
  Widget build(BuildContext context) {
    const tabs = [
      ('postings', 'درخواست کارفرما', Icons.business_center),
      ('seekers', 'کارجویان', Icons.person_search),
      ('groups', 'گروه‌های کارگری', Icons.groups),
      ('drivers', 'رانندگان', Icons.local_shipping),
    ];

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('مدیریت کاریابی'),
          backgroundColor: Colors.green.shade900,
          foregroundColor: Colors.white,
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'کارفرما', icon: Icon(Icons.business_center)),
              Tab(text: 'کارجویان', icon: Icon(Icons.person_search)),
              Tab(text: 'گروه‌ها', icon: Icon(Icons.groups)),
              Tab(text: 'رانندگان', icon: Icon(Icons.local_shipping)),
            ],
          ),
        ),
        body: TabBarView(
          children: tabs.map((tab) {
            return _AdminJobList(
              key: ValueKey(tab.$1),
              token: token,
              kind: tab.$1,
              title: tab.$2,
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _AdminJobList extends StatefulWidget {
  final String token;
  final String kind;
  final String title;

  const _AdminJobList({
    super.key,
    required this.token,
    required this.kind,
    required this.title,
  });

  @override
  State<_AdminJobList> createState() => _AdminJobListState();
}

class _AdminJobListState extends State<_AdminJobList> {
  final String serverUrl = 'http://127.0.0.1:5000';

  List<dynamic> records = [];
  String status = 'pending';
  bool loading = false;
  String error = '';

  Map<String, String> get headers => {
        'Authorization': 'Bearer ${widget.token}',
        'Content-Type': 'application/json',
      };

  @override
  void initState() {
    super.initState();
    loadRecords();
  }

  Future<void> loadRecords() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = Uri.parse(
        '$serverUrl/admin/jobs/${widget.kind}',
      ).replace(queryParameters: {'status': status});

      final response = await http.get(uri, headers: headers);

      if (response.statusCode != 200) {
        throw Exception('خطا در دریافت اطلاعات: ${response.body}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw Exception('پاسخ سرور معتبر نیست');
      }

      if (!mounted) return;
      setState(() => records = decoded);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> reviewRecord(int id, String action) async {
    final approve = action == 'approve';
    final actionTitle = approve ? 'تأیید' : 'رد';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$actionTitle درخواست'),
        content: Text('آیا از $actionTitle این درخواست مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(actionTitle),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse(
          '$serverUrl/admin/jobs/${widget.kind}/$id/$action',
        ),
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception(response.body);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('درخواست با موفقیت $actionTitle شد')),
      );

      await loadRecords();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  String statusLabel(String value) {
    switch (value) {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأیید شده';
      case 'rejected':
        return 'رد شده';
      default:
        return value;
    }
  }

  Widget recordCard(Map<String, dynamic> item) {
    final id = (item['id'] as num).toInt();
    final currentStatus = '${item['status'] ?? ''}';

    const labels = {
      'title': 'عنوان کار',
      'full_name': 'نام شخص',
      'specialty': 'تخصص گروه',
      'skills': 'مهارت‌ها',
      'experience': 'سابقه',
      'job_type': 'نوع کار',
      'vehicle_type': 'نوع وسیله نقلیه',
      'worker_count': 'تعداد نیرو',
      'activity_area': 'محدوده فعالیت',
      'availability_status': 'وضعیت آمادگی',
      'required_skills': 'مهارت موردنیاز',
      'workplace': 'محل کار',
      'address': 'نشانی',
      'duration': 'مدت کار',
      'start_time': 'زمان شروع',
      'description': 'توضیحات',
      'contact_phone': 'شماره تماس',
      'created_at': 'تاریخ ثبت',
    };

    final visibleKeys = switch (widget.kind) {
      'postings' => [
          'title', 'full_name', 'job_type', 'required_skills',
          'worker_count', 'workplace', 'address', 'duration',
          'start_time', 'description', 'contact_phone', 'created_at',
        ],
      'seekers' => [
          'full_name', 'skills', 'experience', 'job_type',
          'activity_area', 'availability_status', 'description',
          'contact_phone', 'created_at',
        ],
      'groups' => [
          'full_name', 'specialty', 'worker_count', 'activity_area',
          'contact_phone', 'created_at',
        ],
      _ => [
          'full_name', 'vehicle_type', 'activity_area',
          'contact_phone', 'created_at',
        ],
    };

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.kind == 'postings'
                  ? '${item['title'] ?? 'درخواست کار'}'
                  : '${item['full_name'] ?? 'درخواست کاریابی'}',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            ...visibleKeys.where((key) {
              final value = item[key];
              return value != null && value.toString().trim().isNotEmpty;
            }).map((key) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text('${labels[key] ?? key}: ${item[key]}'),
              );
            }),
            Text('وضعیت: ${statusLabel(currentStatus)}'),
            if (currentStatus == 'pending') ...[
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => reviewRecord(id, 'approve'),
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    label: const Text('تأیید'),
                  ),
                  TextButton.icon(
                    onPressed: () => reviewRecord(id, 'reject'),
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('رد'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: loadRecords,
      child: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          DropdownButtonFormField<String>(
            value: status,
            decoration: const InputDecoration(
              labelText: 'وضعیت درخواست‌ها',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: 'pending',
                child: Text('در انتظار بررسی'),
              ),
              DropdownMenuItem(
                value: 'approved',
                child: Text('تأیید شده'),
              ),
              DropdownMenuItem(
                value: 'rejected',
                child: Text('رد شده'),
              ),
              DropdownMenuItem(
                value: 'all',
                child: Text('همه'),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => status = value);
              loadRecords();
            },
          ),
          const SizedBox(height: 12),
          if (loading) const Center(child: CircularProgressIndicator()),
          if (error.isNotEmpty)
            Text(error, style: const TextStyle(color: Colors.red)),
          if (!loading && error.isEmpty && records.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('درخواستی پیدا نشد')),
            ),
          ...records.map(
            (item) => recordCard(Map<String, dynamic>.from(item as Map)),
          ),
        ],
      ),
    );
  }
}


class BusinessSearchPage extends StatefulWidget {
  const BusinessSearchPage({super.key});

  @override
  State<BusinessSearchPage> createState() => _BusinessSearchPageState();
}

class _BusinessSearchPageState extends State<BusinessSearchPage> {
  final TextEditingController searchController = TextEditingController();

  List<dynamic> businesses = [];
  bool loading = true;
  String error = '';
  String submittedQuery = '';

  int searchMode = 0;
  int? selectedCategoryId;
  int? selectedSubcategoryId;
  String? selectedJob;
  List<dynamic> categories = [];

  Map<String, dynamic>? get selectedCategoryData {
    for (final item in categories) {
      if (item is Map &&
          item['id'].toString() == selectedCategoryId.toString()) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  List<dynamic> get selectedSubcategories {
    final parent = selectedCategoryData;
    if (parent == null || parent['subcategories'] is! List) return [];
    return parent['subcategories'] as List<dynamic>;
  }



  @override
  void initState() {
    super.initState();
    loadBusinesses();
  }

  Future<void> loadBusinesses() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final response = await http
          .get(Uri.parse('http://127.0.0.1:5000/businesses'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('خطا در دریافت اطلاعات: ${response.statusCode}');
      }

      final data = jsonDecode(utf8.decode(response.bodyBytes));
      final categoryResponse = await http
          .get(Uri.parse('http://127.0.0.1:5000/business-categories'))
          .timeout(const Duration(seconds: 15));

      if (categoryResponse.statusCode != 200) {
        throw Exception('خطا در دریافت رسته‌ها: ${categoryResponse.statusCode}');
      }

      final categoryData = jsonDecode(utf8.decode(categoryResponse.bodyBytes));
      if (!mounted) return;

      setState(() {
        businesses = data;
        categories = categoryData is List ? categoryData : [];
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        error = 'ارتباط با سرور برقرار نشد.\n$e';
      });
    }
  }

  String normalizePersian(String text) {
    return text.toLowerCase()
        .replaceAll('ي', 'ی')
        .replaceAll('ى', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll('ة', 'ه')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll(RegExp(r'[\u200c\u200f\u200e]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<String> get availableJobs {
    final Map<String, String> unique = {};

    for (final business in businesses) {
      final name = (business['name'] ?? '').toString().trim();
      if (name.isEmpty) continue;

      unique.putIfAbsent(normalizePersian(name), () => name);
    }

    final jobs = unique.values.toList();
    jobs.sort((a, b) => a.compareTo(b));
    return jobs;
  }

  List<dynamic> get filteredBusinesses {
    if (searchMode == 0) {
      final query = normalizePersian(submittedQuery);
      if (query.isEmpty) return [];

      final words = query.split(' ').where((word) => word.isNotEmpty);

      return businesses.where((business) {
        final text = normalizePersian([
          business['name'],
          business['owner'],
          business['category'],
          business['category_name'],
          business['subcategory_name'],
          business['custom_subcategory_name'],
          business['description'],
        ].where((value) => value != null).join(' '));

        return words.every((word) => text.contains(word));
      }).toList();
    }

    if (searchMode == 1) {
      if (selectedCategoryId == null) return [];

      return businesses.where((business) {
        final parentMatches =
            business['category_id']?.toString() ==
                selectedCategoryId.toString();

        if (!parentMatches) return false;
        if (selectedSubcategoryId == null) return true;

        return business['subcategory_id']?.toString() ==
            selectedSubcategoryId.toString();
      }).toList();
    }

    if (selectedJob == null) return [];

    return businesses.where((business) {
      return normalizePersian(
        (business['name'] ?? '').toString(),
      ) == normalizePersian(selectedJob!);
    }).toList();
  }


  Future<void> showDetails(dynamic business) async {
    final phone = business['phone'];
    Map<String, dynamic>? profile;

    final profileId = business['profile_id'];

    if (profileId != null) {
      try {
        final response = await http.get(
          Uri.parse('http://127.0.0.1:5000/profiles/$profileId/photo'),
        ).timeout(const Duration(seconds: 15));

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          profile = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        profile = null;
      }
    }

    if (!mounted) return;

    final photoUrl = profile?['photo_url']?.toString();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Directionality(
        textDirection: TextDirection.rtl,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (photoUrl != null && photoUrl.isNotEmpty) ...[
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => Scaffold(
                            backgroundColor: Colors.black,
                            appBar: AppBar(
                              backgroundColor: Colors.black,
                              foregroundColor: Colors.white,
                            ),
                            body: SizedBox.expand(
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  return InteractiveViewer(
                                    minScale: 1,
                                    maxScale: 4,
                                    child: Image.network(
                                      'http://127.0.0.1:5000$photoUrl',
                                      width: constraints.maxWidth,
                                      height: constraints.maxHeight,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) {
                                        return const Icon(
                                          Icons.broken_image,
                                          color: Colors.white,
                                          size: 60,
                                        );
                                      },
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    child: CircleAvatar(
                      radius: 55,
                      backgroundImage: NetworkImage(
                        'http://127.0.0.1:5000$photoUrl',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Text(
                business['name'] ?? '',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF145A32),
                ),
              ),
              const SizedBox(height: 18),
              Text('نام و نام خانوادگی: ${business['owner'] ?? '-'}'),
              const SizedBox(height: 12),
              Text('رسته شغلی: ${business['category'] ?? '-'}'),
              const SizedBox(height: 12),
              Text('نشانی: ${business['address'] ?? '-'}'),
              const SizedBox(height: 12),
              Text('توضیحات و تخصص‌ها: ${business['description'] ?? '-'}'),
              if (phone != null && phone.toString().isNotEmpty) ...[
                const SizedBox(height: 12),
                SelectableText('شماره تماس: $phone'),
              ],
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('بستن'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget modeButton(String title, int mode, IconData icon) {
    final selected = searchMode == mode;

    return Expanded(
      child: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            searchMode = mode;
            submittedQuery = '';
            selectedCategoryId = null;
            selectedSubcategoryId = null;
            selectedJob = null;
            searchController.clear();
          });
        },
        icon: Icon(icon, size: 18),
        label: Text(title),
        style: OutlinedButton.styleFrom(
          backgroundColor: selected
              ? const Color(0xFF145A32)
              : Colors.white,
          foregroundColor: selected
              ? Colors.white
              : const Color(0xFF145A32),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          side: const BorderSide(color: Color(0xFF145A32)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final results = filteredBusinesses;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F4),
        appBar: AppBar(
          title: const Text('جست‌وجوی مشاغل'),
          backgroundColor: const Color(0xFF145A32),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              onPressed: loadBusinesses,
              icon: const Icon(Icons.refresh),
              tooltip: 'به‌روزرسانی',
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 16, 12, 8),
              child: Row(
                children: [
                  modeButton('آزاد', 0, Icons.search),
                  const SizedBox(width: 6),
                  modeButton('رسته', 1, Icons.category),
                  const SizedBox(width: 6),
                  modeButton('عنوان شغل', 2, Icons.work),
                ],
              ),
            ),

            if (searchMode == 0)
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: searchController,
                  onSubmitted: (value) {
                    setState(() => submittedQuery = value);
                  },
                  decoration: InputDecoration(
                    hintText: 'نام شخص، کسب‌وکار یا تخصص',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: () {
                        setState(() {
                          submittedQuery = searchController.text;
                        });
                      },
                      icon: const Icon(Icons.search),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),


            if (searchMode == 1)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    DropdownButtonFormField<int>(
                      value: selectedCategoryId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: '۱. انتخاب رسته اصلی',
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      items: categories.map((item) {
                        final map = Map<String, dynamic>.from(item);
                        return DropdownMenuItem<int>(
                          value: int.tryParse(map['id'].toString()),
                          child: Text(map['name'].toString()),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          selectedCategoryId = value;
                          selectedSubcategoryId = null;
                        });
                      },
                    ),
                    if (selectedCategoryId != null) ...[
                      const SizedBox(height: 12),
                      DropdownButtonFormField<int>(
                        value: selectedSubcategoryId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: '۲. انتخاب زیرشاخه (اختیاری)',
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        items: selectedSubcategories.map((item) {
                          final map = Map<String, dynamic>.from(item);
                          return DropdownMenuItem<int>(
                            value: int.tryParse(map['id'].toString()),
                            child: Text(map['name'].toString()),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() => selectedSubcategoryId = value);
                        },
                      ),
                    ],
                  ],
                ),
              ),


            if (searchMode == 2)
              Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: selectedJob,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: 'انتخاب عنوان شغل یا تخصص',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: availableJobs.map((job) {
                    return DropdownMenuItem<String>(
                      value: job,
                      child: Text(job),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() => selectedJob = value);
                  },
                ),
              ),

            Expanded(
              child: loading
                  ? const Center(child: CircularProgressIndicator())
                  : error.isNotEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(error, textAlign: TextAlign.center),
                                const SizedBox(height: 15),
                                ElevatedButton(
                                  onPressed: loadBusinesses,
                                  child: const Text('تلاش مجدد'),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ((searchMode == 0 && submittedQuery.trim().isEmpty) ||
                         (searchMode == 1 && selectedCategoryId == null) ||
                         (searchMode == 2 && selectedJob == null))
                          ? const Center(
                              child: Text(
                                'روش جست‌وجو را انتخاب و اطلاعات موردنظر را وارد کنید.',
                                textAlign: TextAlign.center,
                              ),
                            )
                          : results.isEmpty
                              ? const Center(child: Text('موردی پیدا نشد.'))
                              : ListView.builder(
                                  itemCount: results.length,
                                  itemBuilder: (context, index) {
                                    final business = results[index];

                                    return Card(
                                      margin: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      child: ListTile(
                                        leading: const CircleAvatar(
                                          backgroundColor: Color(0xFFE2EFE5),
                                          child: Icon(
                                            Icons.store,
                                            color: Color(0xFF145A32),
                                          ),
                                        ),
                                        title: Text(
                                          business['name'] ?? '',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        subtitle: Text(
                                          'صاحب کسب‌وکار: ${business['owner'] ?? '-'}\n'
                                          'رسته: ${business['category'] ?? '-'}\n'
                                          'نشانی: ${business['address'] ?? '-'}',
                                        ),
                                        isThreeLine: true,
                                        trailing: const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 16,
                                        ),
                                        onTap: () => showDetails(business),
                                      ),
                                    );
                                  },
                                ),
            ),
          ],
        ),
      ),
    );
  }
}




class MarketHomePage extends StatelessWidget {
  const MarketHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F3),
        appBar: AppBar(
          title: const Text('بازار محلی'),
          centerTitle: true,
          backgroundColor: const Color(0xFF17324D),
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _marketCard(
              context,
              title: 'بازار روستا',
              subtitle: 'خرید و فروش محصولات و کالاهای مردم روستا',
              icon: Icons.storefront,
              color: const Color(0xFFE2F0E7),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const MarketVillagePage(),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            _marketCard(
              context,
              title: 'فروشگاه اطلس',
              subtitle: 'فروش محصولات منتخب با نشان تجاری اطلس',
              icon: Icons.shopping_bag,
              color: const Color(0xFFF6EBD5),
              onTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('فروشگاه اطلس هنوز فعال نشده است.'),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _marketCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundColor: color,
                child: Icon(
                  icon,
                  size: 30,
                  color: const Color(0xFF17324D),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Colors.black54,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 17),
            ],
          ),
        ),
      ),
    );
  }
}

class MarketVillagePage extends StatefulWidget {
  const MarketVillagePage({super.key});

  @override
  State<MarketVillagePage> createState() => _MarketVillagePageState();
}

class _MarketVillagePageState extends State<MarketVillagePage> {
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _ads = [];
  List<dynamic> _categories = [];

  bool _loading = true;
  String? _error;
  String _adType = '';
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    _loadCategories();
    _loadAds();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await http.get(
        Uri.parse('${AuthService.serverUrl}/market/categories'),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (mounted && data is List) {
          setState(() => _categories = data);
        }
      }
    } catch (_) {}
  }

  Future<void> _loadAds() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final params = <String, String>{};

      if (_adType.isNotEmpty) {
        params['ad_type'] = _adType;
      }

      if (_searchController.text.trim().isNotEmpty) {
        params['q'] = _searchController.text.trim();
      }

      if (_categoryId != null) {
        params['category_id'] = _categoryId.toString();
      }

      final uri = Uri.parse(
        '${AuthService.serverUrl}/market/ads',
      ).replace(queryParameters: params);

      final response = await http.get(uri).timeout(
        const Duration(seconds: 25),
      );

      if (response.statusCode != 200) {
        throw Exception('دریافت آگهی‌ها با خطا روبه‌رو شد');
      }

      final data = jsonDecode(response.body);

      if (data is! List) {
        throw Exception('پاسخ سرور معتبر نیست');
      }

      if (mounted) {
        setState(() {
          _ads = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  String _typeTitle(String? type) {
    switch (type) {
      case 'sale':
        return 'فروش';
      case 'buy_request':
        return 'درخواست خرید';
      case 'custom_order':
        return 'تولید سفارشی';
      default:
        return 'آگهی';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F3),
        appBar: AppBar(
          title: const Text('بازار روستا'),
          centerTitle: true,
          backgroundColor: const Color(0xFF17324D),
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              onPressed: _loadAds,
              icon: const Icon(Icons.refresh),
              tooltip: 'بروزرسانی',
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: const Color(0xFF246B50),
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text('ثبت آگهی'),
          onPressed: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const MarketAdFormPage(),
              ),
            );
            if (result == true) _loadAds();
          },
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 5),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _loadAds(),
                decoration: InputDecoration(
                  hintText: 'جست‌وجوی محصول یا کالا...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: IconButton(
                    onPressed: () {
                      _searchController.clear();
                      _loadAds();
                    },
                    icon: const Icon(Icons.close),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            SizedBox(
              height: 55,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  _typeChip('همه', ''),
                  _typeChip('فروش', 'sale'),
                  _typeChip('درخواست خرید', 'buy_request'),
                  _typeChip('تولید سفارشی', 'custom_order'),
                ],
              ),
            ),
            SizedBox(
              height: 55,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: const Text('همه دسته‌ها'),
                      selected: _categoryId == null,
                      onSelected: (_) {
                        setState(() => _categoryId = null);
                        _loadAds();
                      },
                    ),
                  ),
                  ..._categories.map((category) {
                    final id = category['id'] as int;

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: ChoiceChip(
                        label: Text(category['name']?.toString() ?? ''),
                        selected: _categoryId == id,
                        onSelected: (_) {
                          setState(() => _categoryId = id);
                          _loadAds();
                        },
                      ),
                    );
                  }),
                ],
              ),
            ),
            Expanded(child: _buildAds()),
          ],
        ),
      ),
    );
  }

  Widget _typeChip(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(title),
        selected: _adType == value,
        onSelected: (_) {
          setState(() => _adType = value);
          _loadAds();
        },
      ),
    );
  }

  Widget _buildAds() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _loadAds,
              child: const Text('تلاش دوباره'),
            ),
          ],
        ),
      );
    }

    if (_ads.isEmpty) {
      return const Center(
        child: Text(
          'هنوز آگهی تأییدشده‌ای ثبت نشده است.',
          style: TextStyle(fontSize: 15, color: Colors.black54),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAds,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: _ads.length,
        itemBuilder: (context, index) {
          final ad = Map<String, dynamic>.from(_ads[index]);
          final images = ad['images'] is List ? ad['images'] as List : [];

          final imageUrl = images.isNotEmpty
              ? '${AuthService.serverUrl}${images.first['thumbnail_url']}'
              : null;

          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => MarketAdDetailPage(ad: ad),
                  ),
                );
              },
              child: Row(
                children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: imageUrl == null
                        ? Container(
                            color: const Color(0xFFEAEDE9),
                            child: const Icon(
                              Icons.image_outlined,
                              size: 38,
                              color: Colors.grey,
                            ),
                          )
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.broken_image_outlined,
                            ),
                          ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ad['title']?.toString() ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            _typeTitle(ad['ad_type']?.toString()),
                            style: const TextStyle(
                              color: Color(0xFF246B50),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            (ad['price']?.toString().isNotEmpty ?? false)
                                ? 'قیمت: ${ad['price']}'
                                : 'قیمت: توافقی یا اعلام‌نشده',
                            style: const TextStyle(fontSize: 13),
                          ),
                          if ((ad['address'] ?? '').toString().isNotEmpty)
                            Text(
                              ad['address'].toString(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.chevron_left),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


class MarketAdFormPage extends StatefulWidget {
  const MarketAdFormPage({super.key});

  @override
  State<MarketAdFormPage> createState() => _MarketAdFormPageState();
}

class _MarketAdFormPageState extends State<MarketAdFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _title = TextEditingController();
  final _description = TextEditingController();
  final _price = TextEditingController();
  final _quantity = TextEditingController();
  final _address = TextEditingController();
  final _customCategory = TextEditingController();

  final ImagePicker _picker = ImagePicker();

  List<dynamic> _categories = [];
  List<XFile> _images = [];

  String _adType = 'sale';
  String _condition = 'new';

  int? _categoryId;
  int? _subcategoryId;

  bool _allowPhone = false;
  bool _loadingCategories = true;
  bool _submitting = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _price.dispose();
    _quantity.dispose();
    _address.dispose();
    _customCategory.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final response = await http.get(
        Uri.parse('${AuthService.serverUrl}/market/categories'),
      ).timeout(const Duration(seconds: 20));

      if (response.statusCode != 200) {
        throw Exception('دریافت دسته‌بندی‌ها ناموفق بود');
      }

      final data = jsonDecode(response.body);

      if (data is! List) {
        throw Exception('ساختار دسته‌بندی‌ها معتبر نیست');
      }

      if (mounted) {
        setState(() {
          _categories = data;
          _loadingCategories = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadingCategories = false;
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  Map<String, dynamic>? get _selectedCategory {
    for (final item in _categories) {
      final map = Map<String, dynamic>.from(item);
      if (map['id'].toString() == _categoryId.toString()) {
        return map;
      }
    }
    return null;
  }

  List<dynamic> get _subcategories {
    final category = _selectedCategory;
    if (category == null || category['subcategories'] is! List) {
      return [];
    }
    return category['subcategories'] as List;
  }

  bool get _isOtherSubcategory {
    for (final item in _subcategories) {
      final map = Map<String, dynamic>.from(item);
      if (map['id'].toString() == _subcategoryId.toString()) {
        return map['code'] == 'other';
      }
    }
    return false;
  }

  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage();

      if (picked.isEmpty) return;

      final combined = [..._images, ...picked];

      if (combined.length > 5 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('حداکثر ۵ تصویر برای هر آگهی مجاز است.'),
          ),
        );
      }

      if (mounted) {
        setState(() {
          _images = combined.take(5).toList();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('انتخاب تصویر انجام نشد: $e')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ابتدا وارد حساب کاربری شوید.')),
        );
      }
      return;
    }

    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      final data = <String, dynamic>{
        'ad_type': _adType,
        'title': _title.text.trim(),
        'condition': _condition,
        'description': _description.text.trim(),
        'price': _price.text.trim(),
        'quantity': _quantity.text.trim(),
        'address': _address.text.trim(),
        'allow_phone': _allowPhone,
      };

      if (_categoryId != null) {
        data['category_id'] = _categoryId;
      }

      if (_subcategoryId != null) {
        data['subcategory_id'] = _subcategoryId;
      }

      if (_isOtherSubcategory) {
        data['custom_category_name'] = _customCategory.text.trim();
      }

      final response = await http.post(
        Uri.parse('${AuthService.serverUrl}/market/ads'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(data),
      ).timeout(const Duration(seconds: 40));

      final result = jsonDecode(response.body);

      if (response.statusCode != 201) {
        throw Exception(
          result is Map
              ? result['error']?.toString() ?? 'ثبت آگهی ناموفق بود'
              : 'ثبت آگهی ناموفق بود',
        );
      }

      final adId = result['id'];

      if (_images.isNotEmpty) {
        try {
          final request = http.MultipartRequest(
            'POST',
            Uri.parse('${AuthService.serverUrl}/market/ads/$adId/images'),
          );

          request.headers['Authorization'] = 'Bearer $token';

          for (final image in _images) {
            request.files.add(
              await http.MultipartFile.fromPath('images', image.path),
            );
          }

          final streamed = await request.send().timeout(
            const Duration(seconds: 90),
          );

          if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
            throw Exception('بارگذاری تصاویر ناموفق بود');
          }
        } catch (imageError) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'آگهی ثبت شد، اما بارگذاری تصاویر کامل نشد: $imageError',
                ),
                duration: const Duration(seconds: 6),
              ),
            );
          }
          if (mounted) Navigator.pop(context, true);
          return;
        }
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('آگهی ثبت شد و در انتظار بررسی مدیر است.'),
          ),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Exception: ', '');
        });
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F3),
        appBar: AppBar(
          title: const Text('ثبت آگهی در بازار روستا'),
          centerTitle: true,
          backgroundColor: const Color(0xFF17324D),
          foregroundColor: Colors.white,
        ),
        body: _loadingCategories
            ? const Center(child: CircularProgressIndicator())
            : _buildForm(),
      ),
    );
  }

  Widget _buildForm() {
    if (_categories.isEmpty && _error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _error = null;
                    _loadingCategories = true;
                  });
                  _loadCategories();
                },
                child: const Text('تلاش دوباره'),
              ),
            ],
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'نوع آگهی',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _adType,
            decoration: _decoration('نوع آگهی'),
            items: const [
              DropdownMenuItem(value: 'sale', child: Text('آگهی فروش')),
              DropdownMenuItem(
                value: 'buy_request',
                child: Text('درخواست خرید'),
              ),
              DropdownMenuItem(
                value: 'custom_order',
                child: Text('تولید یا عرضه سفارشی'),
              ),
            ],
            onChanged: _submitting
                ? null
                : (value) {
                    if (value != null) setState(() => _adType = value);
                  },
          ),
          const SizedBox(height: 16),

          TextFormField(
            controller: _title,
            maxLength: 150,
            decoration: _decoration('عنوان آگهی'),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'عنوان آگهی را وارد کنید';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<int>(
            value: _categoryId,
            decoration: _decoration('دسته اصلی'),
            items: _categories.map((item) {
              final category = Map<String, dynamic>.from(item);
              return DropdownMenuItem<int>(
                value: int.tryParse(category['id'].toString()),
                child: Text(category['name']?.toString() ?? ''),
              );
            }).toList(),
            onChanged: (value) {
              setState(() {
                _categoryId = value;
                _subcategoryId = null;
                _customCategory.clear();
              });
            },
          ),
          const SizedBox(height: 12),

          DropdownButtonFormField<int>(
            value: _subcategoryId,
            decoration: _decoration('زیرشاخه'),
            items: _subcategories.map((item) {
              final sub = Map<String, dynamic>.from(item);
              return DropdownMenuItem<int>(
                value: int.tryParse(sub['id'].toString()),
                child: Text(sub['name']?.toString() ?? ''),
              );
            }).toList(),
            onChanged: _categoryId == null
                ? null
                : (value) {
                    setState(() {
                      _subcategoryId = value;
                      _customCategory.clear();
                    });
                  },
          ),

          if (_isOtherSubcategory) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _customCategory,
              decoration: _decoration('نام دسته یا محصول'),
              validator: (value) {
                if (_isOtherSubcategory &&
                    (value == null || value.trim().isEmpty)) {
                  return 'نام مورد دلخواه را وارد کنید';
                }
                return null;
              },
            ),
          ],

          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _condition,
            decoration: _decoration('وضعیت کالا'),
            items: const [
              DropdownMenuItem(value: 'new', child: Text('نو')),
              DropdownMenuItem(value: 'used', child: Text('دست‌دوم')),
              DropdownMenuItem(value: 'custom', child: Text('تولید سفارشی')),
              DropdownMenuItem(
                value: 'unknown',
                child: Text('مشخص نشده'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _condition = value);
            },
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _description,
            maxLines: 4,
            decoration: _decoration('توضیحات', hint: 'مشخصات و توضیحات کالا'),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _price,
            keyboardType: TextInputType.text,
            decoration: _decoration('قیمت', hint: 'مثلاً ۵۰۰۰۰۰ یا توافقی'),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _quantity,
            decoration: _decoration('مقدار و واحد', hint: 'مثلاً ۲۰ کیلو'),
          ),
          const SizedBox(height: 12),

          TextFormField(
            controller: _address,
            decoration: _decoration('محل عرضه یا تحویل'),
          ),
          const SizedBox(height: 16),

          const Text(
            'تصاویر آگهی',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: _submitting ? null : _pickImages,
            icon: const Icon(Icons.add_photo_alternate_outlined),
            label: Text('انتخاب تصویر (${_images.length}/5)'),
          ),

          if (_images.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 100,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: List.generate(_images.length, (index) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.file(
                            File(_images[index].path),
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) {
                              return Container(
                                width: 100,
                                height: 100,
                                color: Colors.black12,
                                child: const Icon(Icons.broken_image),
                              );
                            },
                          ),
                        ),
                        Positioned(
                          top: 2,
                          right: 2,
                          child: IconButton(
                            onPressed: () {
                              setState(() => _images.removeAt(index));
                            },
                            icon: const Icon(Icons.cancel, color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
          ],

          const SizedBox(height: 12),
          CheckboxListTile(
            value: _allowPhone,
            contentPadding: EdgeInsets.zero,
            title: const Text('نمایش شماره تماس در آگهی'),
            subtitle: const Text(
              'نمایش شماره فقط در صورت تأیید شماره و اجازه پروفایل امکان‌پذیر است.',
            ),
            onChanged: (value) {
              setState(() => _allowPhone = value ?? false);
            },
          ),

          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red),
            ),
          ],

          const SizedBox(height: 20),
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_submitting ? 'در حال ثبت...' : 'ثبت آگهی'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF246B50),
                foregroundColor: Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}


class MarketAdDetailPage extends StatelessWidget {
  final Map<String, dynamic> ad;

  const MarketAdDetailPage({super.key, required this.ad});

  @override
  Widget build(BuildContext context) {
    final images = ad['images'] is List ? ad['images'] as List : [];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF7F7F3),
        appBar: AppBar(
          title: const Text('جزئیات آگهی'),
          backgroundColor: const Color(0xFF17324D),
          foregroundColor: Colors.white,
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (images.isNotEmpty)
              SizedBox(
                height: 270,
                child: PageView.builder(
                  itemCount: images.length,
                  itemBuilder: (context, index) {
                    final url = '${AuthService.serverUrl}'
                        '${images[index]['original_url']}';

                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => Scaffold(
                              backgroundColor: Colors.black,
                              appBar: AppBar(
                                backgroundColor: Colors.black,
                                foregroundColor: Colors.white,
                              ),
                              body: Center(
                                child: InteractiveViewer(
                                  minScale: 0.5,
                                  maxScale: 5,
                                  child: Image.network(
                                    url,
                                    fit: BoxFit.contain,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image_outlined,
                          size: 60,
                        ),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 18),
            Text(
              ad['title']?.toString() ?? '',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
              ),
            ),
            const SizedBox(height: 12),
            _detailRow('نوع آگهی', _typeTitle(ad['ad_type']?.toString())),
            _detailRow('دسته‌بندی', ad['category']?.toString() ?? '—'),
            _detailRow('قیمت', ad['price']?.toString() ?? 'توافقی'),
            _detailRow('مقدار', ad['quantity']?.toString() ?? '—'),
            _detailRow('وضعیت کالا', ad['condition']?.toString() ?? '—'),
            _detailRow('محل عرضه', ad['address']?.toString() ?? '—'),
            const Divider(height: 28),
            const Text(
              'توضیحات',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              (ad['description'] ?? '').toString().isEmpty
                  ? 'توضیحی ثبت نشده است.'
                  : ad['description'].toString(),
              style: const TextStyle(height: 1.8),
            ),
            const SizedBox(height: 20),
            if ((ad['full_name'] ?? '').toString().isNotEmpty)
              _detailRow('فروشنده', ad['full_name'].toString()),
            if ((ad['contact_phone'] ?? '').toString().isNotEmpty)
              SelectableText(
                'شماره تماس: ${ad['contact_phone']}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _typeTitle(String? type) {
    switch (type) {
      case 'sale':
        return 'فروش';
      case 'buy_request':
        return 'درخواست خرید';
      case 'custom_order':
        return 'تولید سفارشی';
      default:
        return 'آگهی';
    }
  }

  Widget _detailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 105,
            child: Text(
              '$title:',
              style: const TextStyle(color: Colors.black54),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}


class MyProfilePage extends StatefulWidget {
  const MyProfilePage({super.key});

  @override
  State<MyProfilePage> createState() => _MyProfilePageState();
}

class _MyProfilePageState extends State<MyProfilePage> {
  static const String serverUrl = 'http://127.0.0.1:5000';

  late Future<Map<String, dynamic>> profileFuture;

  @override
  void initState() {
    super.initState();
    profileFuture = loadProfile();
  }

  int? currentProfileId;

  Future<Map<String, String>> _profileAuthHeaders() async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('ابتدا وارد حساب شوید');
    }
    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
    };
  }

  Future<Map<String, dynamic>> loadProfile() async {
    final token = await AuthService.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('ابتدا وارد حساب شوید');
    }

    final me = await AuthService.getMe();
    final profile = me['profile'];
    if (profile is! Map || profile['id'] == null) {
      throw Exception('اطلاعات حساب کاربری دریافت نشد');
    }

    currentProfileId = int.tryParse(profile['id'].toString());
    if (currentProfileId == null) {
      throw Exception('شناسه پروفایل معتبر نیست');
    }

    final response = await http.get(
      Uri.parse('$serverUrl/profiles/$currentProfileId/private'),
      headers: {'Authorization': 'Bearer $token'},
    ).timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw Exception('دریافت اطلاعات پروفایل ناموفق بود');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  String statusTitle(dynamic status) {
    switch (status?.toString()) {
      case 'approved':
        return 'تأیید شده';
      case 'pending':
        return 'در انتظار تأیید';
      case 'rejected':
        return 'رد شده';
      case 'deleted':
        return 'حذف شده';
      default:
        return status?.toString() ?? 'نامشخص';
    }
  }

  Color statusColor(dynamic status) {
    switch (status?.toString()) {
      case 'approved':
        return Colors.green;
      case 'pending':
        return Colors.orange;
      case 'rejected':
      case 'deleted':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget sectionTitle(String title, IconData icon, int count) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF145A32)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          CircleAvatar(
            radius: 13,
            backgroundColor: const Color(0xFFE0EEE5),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Color(0xFF145A32),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget statusChip(dynamic status) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        statusTitle(status),
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }


  Future<void> showEditBusinessDialog(Map<String, dynamic> item) async {
    final name = TextEditingController(text: item['name']?.toString() ?? '');
    final owner = TextEditingController(text: item['owner']?.toString() ?? '');
    final phone = TextEditingController(text: item['phone']?.toString() ?? '');
    final category = TextEditingController(text: item['category']?.toString() ?? '');
    final address = TextEditingController(text: item['address']?.toString() ?? '');
    final description = TextEditingController(text: item['description']?.toString() ?? '');
    bool allowPhone = item['allow_phone'] == 1 || item['allow_phone'] == true;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('درخواست ویرایش کسب‌وکار'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: name, decoration: const InputDecoration(labelText: 'نام کسب‌وکار')),
                TextField(controller: owner, decoration: const InputDecoration(labelText: 'نام صاحب کسب‌وکار')),
                TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'شماره تماس')),
                TextField(controller: category, decoration: const InputDecoration(labelText: 'دسته‌بندی')),
                TextField(controller: address, decoration: const InputDecoration(labelText: 'نشانی')),
                TextField(controller: description, maxLines: 3, decoration: const InputDecoration(labelText: 'توضیحات')),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: allowPhone,
                  title: const Text('اجازه انتشار شماره تماس'),
                  onChanged: (v) => setDialogState(() => allowPhone = v ?? false),
                ),
                const Text(
                  'اطلاعات جدید پس از تأیید مدیر جایگزین اطلاعات فعلی می‌شود.',
                  style: TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.pop(dialogContext),
              child: const Text('انصراف'),
            ),
            ElevatedButton(
              onPressed: submitting ? null : () async {
                if (name.text.trim().isEmpty || category.text.trim().isEmpty) {
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    const SnackBar(content: Text('نام و دسته‌بندی الزامی است')),
                  );
                  return;
                }
                setDialogState(() => submitting = true);
                try {
                  final response = await http.post(
                    Uri.parse('$serverUrl/businesses/${item['id']}/edit-request'),
                    headers: await _profileAuthHeaders(),
                    body: jsonEncode({
                      'name': name.text.trim(),
                      'owner': owner.text.trim(),
                      'phone': phone.text.trim(),
                      'category': category.text.trim(),
                      'address': address.text.trim(),
                      'description': description.text.trim(),
                      'allow_phone': allowPhone ? 1 : 0,
                    }),
                  ).timeout(const Duration(seconds: 15));

                  final result = jsonDecode(response.body);
                  if (response.statusCode == 201) {
                    if (!mounted) return;
                    Navigator.pop(dialogContext);
                    setState(() => profileFuture = loadProfile());
                    ScaffoldMessenger.of(this.context).showSnackBar(
                      const SnackBar(content: Text('درخواست ویرایش برای بررسی مدیر ارسال شد.')),
                    );
                  } else {
                    throw Exception(result['error'] ?? 'ثبت درخواست ناموفق بود');
                  }
                } catch (e) {
                  setDialogState(() => submitting = false);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text('خطا: $e')),
                  );
                }
              },
              child: submitting
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('ارسال درخواست'),
            ),
          ],
        ),
      ),
    );

    name.dispose();
    owner.dispose();
    phone.dispose();
    category.dispose();
    address.dispose();
    description.dispose();
  }

  Future<void> deleteBusiness(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف کسب‌وکار'),
        content: Text('آیا از حذف «${item['name']}» اطمینان داری؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('حذف شود'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/businesses/${item['id']}/delete-request'),
        headers: await _profileAuthHeaders(),
      ).timeout(const Duration(seconds: 15));

      final result = jsonDecode(response.body);
      if (response.statusCode == 200) {
        if (!mounted) return;
        setState(() => profileFuture = loadProfile());
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('کسب‌وکار حذف شد و سابقه آن حفظ گردید.')),
        );
      } else {
        throw Exception(result['error'] ?? 'حذف انجام نشد');
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در حذف: $e')),
      );
    }
  }

  Widget businessCard(Map<String, dynamic> item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFE0EEE5),
          child: Icon(Icons.store, color: Color(0xFF145A32)),
        ),
        title: Text(
          item['name']?.toString() ?? 'بدون عنوان',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(item['category']?.toString() ?? 'بدون دسته‌بندی'),
        trailing: SizedBox(
          width: 112,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              statusChip(item['status']),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'ویرایش',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit, color: Colors.blue),
                    onPressed: () => showEditBusinessDialog(item),
                  ),
                  IconButton(
                    tooltip: 'حذف',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                    onPressed: () => deleteBusiness(item),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget simpleCard({
    required IconData icon,
    required String title,
    String? subtitle,
    dynamic status,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF145A32)),
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        trailing: status == null ? null : statusChip(status),
      ),
    );
  }


  Future<void> showEditProfileDialog(
      Map<String, dynamic> profile) async {
    final nameController = TextEditingController(
      text: profile['full_name']?.toString() ?? '',
    );
    final bioController = TextEditingController(
      text: profile['bio']?.toString() ?? '',
    );
    final addressController = TextEditingController(
      text: profile['address']?.toString() ?? '',
    );

    bool allowPhone = profile['allow_phone'] == 1;
    bool submitting = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('ویرایش اطلاعات پروفایل'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameController,
                      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی ]'))],
                      decoration: const InputDecoration(
                        labelText: 'نام و نام خانوادگی',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: bioController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'معرفی و توضیحات',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: addressController,
                      decoration: const InputDecoration(
                        labelText: 'نشانی',
                      ),
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: allowPhone,
                      title: const Text(
                        'اجازه انتشار شماره موبایل',
                      ),
                      onChanged: (value) {
                        setDialogState(() {
                          allowPhone = value ?? false;
                        });
                      },
                    ),
                    const Text(
                      'شماره موبایل فقط با رضایت شما منتشر می‌شود.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text('انصراف'),
                ),
                ElevatedButton(
                  onPressed: submitting
                      ? null
                      : () async {
                          final editedName = nameController.text.trim();
                          if (!RegExp(r'^[اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+(?: [اآبپتثجچحخدذرزژسشصضطظعغفقکگلمنوهی]+)*$').hasMatch(editedName)) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('نام و نام خانوادگی را فقط با حروف فارسی وارد کنید.'),
                              ),
                            );
                            return;
                          }

                          setDialogState(() {
                            submitting = true;
                          });

                          try {
                            final response = await http.post(
                              Uri.parse(
                                '$serverUrl/profiles/${currentProfileId!}/edit-request',
                              ),
                              headers: await _profileAuthHeaders(),
                              body: jsonEncode({
                                'full_name': nameController.text.trim(),
                                'bio': bioController.text.trim(),
                                'address': addressController.text.trim(),
                                'allow_phone': allowPhone,
                              }),
                            ).timeout(const Duration(seconds: 15));

                            final result =
                                jsonDecode(response.body);

                            if (response.statusCode == 201) {
                              if (!mounted) return;

                              Navigator.pop(dialogContext);

                              setState(() {
                                profileFuture = loadProfile();
                              });

                              ScaffoldMessenger.of(this.context)
                                  .showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'درخواست ویرایش برای تأیید مدیر ارسال شد.',
                                  ),
                                ),
                              );
                            } else {
                              throw Exception(
                                result['error'] ??
                                    'ثبت درخواست ناموفق بود',
                              );
                            }
                          } catch (e) {
                            setDialogState(() {
                              submitting = false;
                            });

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('خطا: $e'),
                              ),
                            );
                          }
                        },
                  child: submitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Text('ارسال درخواست'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    bioController.dispose();
    addressController.dispose();
  }


  Future<void> chooseAndUploadPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1200,
        maxHeight: 1200,
      );

      if (image == null) return;

      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$serverUrl/profiles/${currentProfileId!}/photo'),
      );
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        throw Exception('ابتدا وارد حساب شوید');
      }
      request.headers['Authorization'] = 'Bearer $token';

      request.files.add(
        await http.MultipartFile.fromPath('photo', image.path),
      );

      final streamed = await request.send().timeout(
        const Duration(seconds: 45),
      );

      final response = await http.Response.fromStream(streamed);
      final result = jsonDecode(response.body);

      if (response.statusCode != 200) {
        throw Exception(result['error'] ?? 'بارگذاری عکس ناموفق بود');
      }

      if (!mounted) return;

      setState(() {
        profileFuture = loadProfile();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('عکس پروفایل با موفقیت ذخیره شد')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در بارگذاری عکس: $e')),
      );
    }
  }

  Future<void> showPhotoOptions() async {
    await showModalBottomSheet(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('گرفتن عکس با دوربین'),
              onTap: () {
                Navigator.pop(sheetContext);
                chooseAndUploadPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('انتخاب عکس از گالری'),
              onTap: () {
                Navigator.pop(sheetContext);
                chooseAndUploadPhoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildProfile(Map<String, dynamic> data) {
    final profile = Map<String, dynamic>.from(data['profile'] ?? {});
    final businesses = List<Map<String, dynamic>>.from(
      (data['businesses'] ?? []).map(
        (item) => Map<String, dynamic>.from(item),
      ),
    );
    final skills = List<Map<String, dynamic>>.from(
      (data['skills'] ?? []).map(
        (item) => Map<String, dynamic>.from(item),
      ),
    );
    final roles = List<Map<String, dynamic>>.from(
      (data['roles'] ?? []).map(
        (item) => Map<String, dynamic>.from(item),
      ),
    );
    final activities = List<Map<String, dynamic>>.from(
      (data['activities'] ?? []).map(
        (item) => Map<String, dynamic>.from(item),
      ),
    );

    final approved = businesses.where(
      (item) => item['status'] == 'approved',
    ).length;
    final pending = businesses.where(
      (item) => item['status'] == 'pending',
    ).length;
    final deleted = businesses.where(
      (item) => item['status'] == 'deleted',
    ).length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Builder(
                  builder: (context) {
                    final photoPath = profile['photo_path']?.toString();
                    final photoFile = (photoPath != null && photoPath.isNotEmpty)
                        ? photoPath.split('/').last
                        : null;

                    return Column(
                      children: [
                        Stack(
                          children: [
                            GestureDetector(
                              onTap: photoFile == null
                                  ? null
                                  : () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => Scaffold(
                                            backgroundColor: Colors.black,
                                            appBar: AppBar(
                                              backgroundColor: Colors.black,
                                              foregroundColor: Colors.white,
                                            ),
                                            body: SizedBox.expand(
                                              child: LayoutBuilder(
                                                builder: (context, constraints) {
                                                  return InteractiveViewer(
                                                    minScale: 1,
                                                    maxScale: 4,
                                                    child: Image.network(
                                                      '$serverUrl/profile-photos/$photoFile',
                                                      width: constraints.maxWidth,
                                                      height: constraints.maxHeight,
                                                      fit: BoxFit.contain,
                                                      filterQuality: FilterQuality.high,
                                                      errorBuilder: (context, error, stackTrace) {
                                                        return const Center(
                                                          child: Icon(
                                                            Icons.broken_image,
                                                            color: Colors.white,
                                                            size: 60,
                                                          ),
                                                        );
                                                      },
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                              child: CircleAvatar(
                                radius: 52,
                                backgroundColor: const Color(0xFFE0EEE5),
                                backgroundImage: photoFile == null
                                    ? null
                                    : NetworkImage(
                                        '$serverUrl/profile-photos/$photoFile',
                                      ),
                                child: photoFile == null
                                    ? const Icon(
                                        Icons.person,
                                        size: 58,
                                        color: Color(0xFF145A32),
                                      )
                                    : null,
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              right: 0,
                              child: CircleAvatar(
                                radius: 17,
                                backgroundColor: const Color(0xFF145A32),
                                child: IconButton(
                                  padding: EdgeInsets.zero,
                                  iconSize: 18,
                                  tooltip: 'تغییر عکس پروفایل',
                                  onPressed: showPhotoOptions,
                                  icon: const Icon(
                                    Icons.camera_alt,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: showPhotoOptions,
                          icon: const Icon(Icons.photo_camera),
                          label: const Text('انتخاب یا تغییر عکس'),
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Text(
                  profile['full_name']?.toString() ?? 'بدون نام',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text('شناسه پروفایل: ${profile['id']}'),
                const SizedBox(height: 8),
                Text('شماره موبایل: ${profile['phone'] ?? 'ثبت نشده'}'),
                const SizedBox(height: 8),
                statusChip(profile['status']),
                const SizedBox(height: 8),
                Text(
                  profile['phone_verified'] == 1
                      ? 'موبایل تأیید شده'
                      : 'موبایل هنوز تأیید نشده است',
                  style: const TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 15),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => showEditProfileDialog(profile),
                    icon: const Icon(Icons.edit),
                    label: const Text('ویرایش پروفایل'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF145A32),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        sectionTitle('خلاصه کسب‌وکارهای من', Icons.analytics_outlined,
            businesses.length),
        Row(
          children: [
            Expanded(child: _countBox('تأییدشده', approved, Colors.green)),
            const SizedBox(width: 7),
            Expanded(child: _countBox('در انتظار', pending, Colors.orange)),
            const SizedBox(width: 7),
            Expanded(child: _countBox('حذف‌شده', deleted, Colors.red)),
          ],
        ),
        sectionTitle('کسب‌وکارهای من', Icons.store_outlined,
            businesses.length),
        if (businesses.isEmpty)
          const Text('هنوز کسب‌وکاری ثبت نشده است.'),
        ...businesses.map(businessCard),
        sectionTitle('مهارت‌ها و تخصص‌های من', Icons.handyman_outlined,
            skills.length),
        if (skills.isEmpty)
          const Text('هنوز تخصصی ثبت نشده است.'),
        ...skills.map((item) => simpleCard(
              icon: Icons.build_outlined,
              title: item['skill_name']?.toString() ?? '',
              subtitle: item['description']?.toString(),
              status: item['status'],
            )),
        sectionTitle('نقش‌های من در اطلس', Icons.badge_outlined,
            roles.length),
        if (roles.isEmpty)
          const Text('هنوز نقشی ثبت نشده است.'),
        ...roles.map((item) => simpleCard(
              icon: Icons.person_outline,
              title: item['role']?.toString() ?? '',
            )),
        sectionTitle('سایر فعالیت‌های من', Icons.list_alt,
            activities.length),
        if (activities.isEmpty)
          const Text('هنوز فعالیت ماژولی ثبت نشده است.'),
        ...activities.map((item) => simpleCard(
              icon: Icons.assignment_outlined,
              title: item['title']?.toString() ?? 'فعالیت',
              subtitle: statusTitle(item['status']),
            )),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              profileFuture = loadProfile();
            });
          },
          icon: const Icon(Icons.refresh),
          label: const Text('به‌روزرسانی اطلاعات'),
        ),
      ],
    );
  }

  Widget _countBox(String title, int count, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(title, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F4),
        appBar: AppBar(
          title: const Text(
            'مدیریت اطلاعات من',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: const Color(0xFF145A32),
          iconTheme: const IconThemeData(color: Colors.white),
          centerTitle: true,
        ),
        body: FutureBuilder<Map<String, dynamic>>(
          future: profileFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.cloud_off, size: 48),
                      const SizedBox(height: 12),
                      const Text(
                        'دریافت اطلاعات پروفایل ناموفق بود.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: () {
                          setState(() {
                            profileFuture = loadProfile();
                          });
                        },
                        child: const Text('تلاش دوباره'),
                      ),
                    ],
                  ),
                ),
              );
            }

            return buildProfile(snapshot.data!);
          },
        ),
      ),
    );
  }
}


// ================= JOB SEEKER MENU =================

class JobSeekerMenuPage extends StatelessWidget {
  const JobSeekerMenuPage({super.key});

  static const List<Map<String, dynamic>> options = [
    {
      'title': 'ثبت‌نام نیروی کار انفرادی',
      'subtitle': 'معرفی مهارت و آمادگی برای کار',
      'icon': Icons.person_search,
    },
    {
      'title': 'ثبت گروه کارگری (سرگروه)',
      'subtitle': 'معرفی گروه و تعداد نیروهای آماده‌به‌کار',
      'icon': Icons.groups,
    },
    {
      'title': 'رانندگان دارای وسیله نقلیه',
      'subtitle': 'معرفی وسیله نقلیه و محدوده فعالیت',
      'icon': Icons.local_shipping,
    },
    {
      'title': 'مشاهده و جست‌وجوی نیروی کار',
      'subtitle': 'مشاهده افراد و گروه‌های آماده‌به‌کار',
      'icon': Icons.search,
    },
    {
      'title': 'مشاهده فرصت‌های کاری',
      'subtitle': 'مشاهده درخواست‌های تأییدشده کارفرمایان',
      'icon': Icons.work_outline,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('جویای کار هستم'),
        backgroundColor: const Color(0xFF145A32),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'در این بخش می‌توانید به‌عنوان نیروی کار انفرادی، '
                'سرگروه کارگری یا راننده دارای وسیله نقلیه فعالیت خود '
                'را معرفی کنید.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...options.map(
            (option) => Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(
                  option['icon'] as IconData,
                  color: const Color(0xFF145A32),
                  size: 30,
                ),
                title: Text(
                  option['title'] as String,
                  textDirection: TextDirection.rtl,
                ),
                subtitle: Text(
                  option['subtitle'] as String,
                  textDirection: TextDirection.rtl,
                ),
                trailing: const Icon(Icons.arrow_forward_ios, size: 17),
                onTap: () {
                  if (option['title'] == 'مشاهده فرصت‌های کاری') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const JobOpportunitiesPage(),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('این بخش در مرحله بعد فعال می‌شود.'),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.arrow_back, color: Colors.grey),
              title: const Text('بازگشت به صفحه اصلی'),
              onTap: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
    );
  }
}


// ================= JOB OPPORTUNITIES PAGE =================

class JobOpportunitiesPage extends StatefulWidget {
  const JobOpportunitiesPage({super.key});

  @override
  State<JobOpportunitiesPage> createState() =>
      _JobOpportunitiesPageState();
}

class _JobOpportunitiesPageState extends State<JobOpportunitiesPage> {
  static const String serverUrl = 'http://127.0.0.1:5000';

  List<Map<String, dynamic>> jobs = [];
  bool loading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadJobs();
  }

  Future<void> loadJobs() async {
    if (mounted) {
      setState(() {
        loading = true;
        error = null;
      });
    }

    try {
      final response = await http
          .get(Uri.parse('$serverUrl/jobs/postings?village_id=1'))
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        throw Exception('دریافت فرصت‌های کاری ناموفق بود '
            '(کد ${response.statusCode})');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw Exception('پاسخ سرور معتبر نیست.');
      }

      final result = decoded
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();

      if (!mounted) return;
      setState(() {
        jobs = result;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = 'ارتباط با سرور برقرار نشد. '
            'از روشن بودن سرور اطلس مطمئن شوید.';
        loading = false;
      });
    }
  }

  Widget detail(String label, dynamic value, IconData icon) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text == 'null') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: const Color(0xFF145A32)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '$label: $text',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  Widget jobCard(Map<String, dynamic> job) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              job['title']?.toString() ?? 'فرصت شغلی',
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF145A32),
              ),
            ),
            detail('نوع کار', job['job_type'], Icons.work_outline),
            detail('تخصص موردنیاز', job['required_skills'], Icons.build),
            detail('تعداد نیروی موردنیاز', job['worker_count'], Icons.groups),
            detail('محل کار', job['workplace'], Icons.location_on_outlined),
            detail('نشانی', job['address'], Icons.place_outlined),
            detail('مدت کار', job['duration'], Icons.timelapse),
            detail('زمان شروع', job['start_time'], Icons.event),
            detail('توضیحات', job['description'], Icons.description_outlined),
            detail('کارفرما', job['full_name'], Icons.person_outline),
            if ((job['phone']?.toString().trim() ?? '').isNotEmpty)
              detail('شماره تماس', job['phone'], Icons.phone_outlined),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('فرصت‌های کاری'),
        backgroundColor: const Color(0xFF145A32),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadJobs,
            icon: const Icon(Icons.refresh),
            tooltip: 'تازه‌سازی',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.wifi_off, size: 42),
                        const SizedBox(height: 12),
                        Text(error!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: loadJobs,
                          child: const Text('تلاش دوباره'),
                        ),
                      ],
                    ),
                  ),
                )
              : jobs.isEmpty
                  ? RefreshIndicator(
                      onRefresh: loadJobs,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: const [
                          SizedBox(height: 150),
                          Center(
                            child: Text(
                              'در حال حاضر فرصت کاری تأییدشده‌ای وجود ندارد.',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: loadJobs,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.all(16),
                        children: [
                          Text(
                            '${jobs.length} فرصت کاری تأییدشده',
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...jobs.map(jobCard),
                        ],
                      ),
                    ),
    );
  }
}


// ================= EMPLOYER PAGE =================

class JobRequestPage extends StatefulWidget {
  const JobRequestPage({super.key});

  @override
  State<JobRequestPage> createState() => _JobRequestPageState();
}

class _JobRequestPageState extends State<JobRequestPage> {
  static const String serverUrl = 'http://127.0.0.1:5000';

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _countController = TextEditingController();
  final _skillsController = TextEditingController();
  final _workplaceController = TextEditingController();
  final _addressController = TextEditingController();
  final _durationController = TextEditingController();
  final _startTimeController = TextEditingController();

  String _jobType = 'کارگری ساده';
  bool _submitting = false;

  final List<String> _jobTypes = [
    'کارگری ساده',
    'ساختمانی',
    'کشاورزی',
    'دامداری',
    'فنی و تخصصی',
    'حمل‌ونقل',
    'سایر',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _countController.dispose();
    _skillsController.dispose();
    _workplaceController.dispose();
    _addressController.dispose();
    _durationController.dispose();
    _startTimeController.dispose();
    super.dispose();
  }

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    final workerCount = int.tryParse(_countController.text.trim());
    if (workerCount == null || workerCount <= 0) {
      _message('تعداد نیرو باید عدد صحیح بزرگ‌تر از صفر باشد.');
      return;
    }

    final token = await AuthService.getToken();

    if (token == null || token.isEmpty) {
      if (mounted) {
        _message('نشست کاربری معتبر نیست. لطفاً دوباره وارد شوید.');
      }
      return;
    }

    setState(() => _submitting = true);

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/jobs/postings'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'title': _titleController.text.trim(),
          'required_skills': _skillsController.text.trim(),
          'worker_count': workerCount,
          'job_type': _jobType,
          'workplace': _workplaceController.text.trim(),
          'address': _addressController.text.trim(),
          'duration': _durationController.text.trim(),
          'start_time': _startTimeController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 20));

      final data = jsonDecode(response.body);

      if (!mounted) return;

      if (response.statusCode == 201) {
        _message('درخواست شما ثبت شد و پس از تأیید منتشر می‌شود.');
        Navigator.pop(context);
      } else if (response.statusCode == 401) {
        _message('نشست کاربری معتبر نیست. دوباره وارد شوید.');
      } else {
        _message(data['error']?.toString() ?? 'ثبت درخواست انجام نشد.');
      }
    } catch (e) {
      if (mounted) {
        _message('ارتباط با سرور برقرار نشد. دوباره تلاش کنید.');
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _decoration(String label, {String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 14,
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: _decoration(label, hint: hint),
        validator: (value) {
          if (required && (value == null || value.trim().isEmpty)) {
            return 'این قسمت را تکمیل کنید.';
          }
          return null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('نیروی کار می‌خواهم'),
        backgroundColor: const Color(0xFF145A32),
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'ثبت درخواست نیروی کار',
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'درخواست با استفاده از پروفایل و حساب کاربری شما ثبت می‌شود.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 22),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _field(
                    _titleController,
                    'عنوان کار',
                    hint: 'مثلاً کارگر ساختمانی موردنیاز است',
                    required: true,
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: DropdownButtonFormField<String>(
                      value: _jobType,
                      decoration: _decoration('نوع کار'),
                      items: _jobTypes.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Text(type),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _jobType = value);
                        }
                      },
                    ),
                  ),
                  _field(
                    _countController,
                    'تعداد نیروی موردنیاز',
                    keyboardType: TextInputType.number,
                    required: true,
                  ),
                  _field(
                    _skillsController,
                    'مهارت موردنیاز',
                    hint: 'مثلاً بنایی، جوشکاری یا کارگر ساده',
                    required: true,
                  ),
                  _field(
                    _workplaceController,
                    'محل یا نوع محل انجام کار',
                    hint: 'مثلاً ساختمان مسکونی یا زمین کشاورزی',
                  ),
                  _field(
                    _addressController,
                    'نشانی محل انجام کار',
                  ),
                  _field(
                    _durationController,
                    'مدت انجام کار',
                    hint: 'مثلاً سه روز یا یک ماه',
                  ),
                  _field(
                    _startTimeController,
                    'زمان شروع کار',
                    hint: 'مثلاً از هفته آینده',
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'توافق مالی مستقیماً بین کارفرما و نیروی کار انجام می‌شود.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 18),
                  ElevatedButton.icon(
                    onPressed: _submitting ? null : _submitForm,
                    icon: const Icon(Icons.send),
                    label: Padding(
                      padding: const EdgeInsets.all(13),
                      child: Text(
                        _submitting ? 'در حال ثبت...' : 'ثبت درخواست نیرو',
                        style: const TextStyle(fontSize: 16),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF145A32),
                      foregroundColor: Colors.white,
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
}


class AdminProfilesPage extends StatefulWidget {
  final String token;

  const AdminProfilesPage({super.key, required this.token});

  @override
  State<AdminProfilesPage> createState() => _AdminProfilesPageState();
}

class _AdminProfilesPageState extends State<AdminProfilesPage> {
  final String serverUrl = 'http://127.0.0.1:5000';

  List<dynamic> profiles = [];
  String status = 'pending';
  bool loading = false;
  String error = '';

  Map<String, String> get headers => {
        'Authorization': 'Bearer ${widget.token}',
        'Content-Type': 'application/json',
      };

  @override
  void initState() {
    super.initState();
    loadProfiles();
  }

  Future<void> loadProfiles() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = Uri.parse('$serverUrl/admin/profiles')
          .replace(queryParameters: {'status': status});

      final response = await http.get(uri, headers: headers);

      if (response.statusCode != 200) {
        throw Exception('خطا در دریافت پروفایل‌ها: ${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw Exception('پاسخ سرور معتبر نیست');
      }

      if (!mounted) return;
      setState(() => profiles = decoded);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> reviewProfile(int id, String action) async {
    final approve = action == 'approve';
    final title = approve ? 'تأیید' : 'رد';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$title پروفایل'),
        content: Text('آیا از $title این پروفایل مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/admin/profiles/$id/$action'),
        headers: headers,
      );

      if (response.statusCode != 200) {
        throw Exception('خطا در ثبت تصمیم: ${response.statusCode}');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('پروفایل با موفقیت $title شد')),
      );

      await loadProfiles();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  String statusLabel(String value) {
    switch (value) {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأیید شده';
      case 'rejected':
        return 'رد شده';
      default:
        return value;
    }
  }

  Widget profileCard(Map<String, dynamic> item) {
    final id = (item['id'] as num).toInt();
    final currentStatus = '${item['status'] ?? ''}';
    final name = '${item['full_name'] ?? 'بدون نام'}';
    final bio = '${item['bio'] ?? ''}';
    final createdAt = '${item['created_at'] ?? ''}';
    final phoneVerified = item['phone_verified'] == 1 ||
        item['phone_verified'] == true;

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (bio.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('توضیحات: $bio'),
            ],
            if (createdAt.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('تاریخ ثبت: $createdAt'),
            ],
            const SizedBox(height: 6),
            Text(
              phoneVerified
                  ? 'وضعیت تلفن: تأیید شده'
                  : 'وضعیت تلفن: تأیید نشده',
              style: TextStyle(
                color: phoneVerified ? Colors.green : Colors.orange,
              ),
            ),
            const SizedBox(height: 6),
            Text('وضعیت پروفایل: ${statusLabel(currentStatus)}'),
            if (currentStatus == 'pending') ...[
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: () => reviewProfile(id, 'approve'),
                    icon: const Icon(Icons.check_circle, color: Colors.green),
                    label: const Text('تأیید پروفایل'),
                  ),
                  TextButton.icon(
                    onPressed: () => reviewProfile(id, 'reject'),
                    icon: const Icon(Icons.cancel, color: Colors.red),
                    label: const Text('رد پروفایل'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت پروفایل کاربران'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadProfiles,
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: loadProfiles,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            DropdownButtonFormField<String>(
              value: status,
              decoration: const InputDecoration(
                labelText: 'وضعیت پروفایل‌ها',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('در انتظار بررسی'),
                ),
                DropdownMenuItem(
                  value: 'approved',
                  child: Text('تأیید شده'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('رد شده'),
                ),
                DropdownMenuItem(
                  value: 'all',
                  child: Text('همه'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => status = value);
                loadProfiles();
              },
            ),
            const SizedBox(height: 12),
            if (loading) const Center(child: CircularProgressIndicator()),
            if (error.isNotEmpty)
              Text(error, style: const TextStyle(color: Colors.red)),
            if (!loading && error.isEmpty && profiles.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: Text('پروفایلی پیدا نشد')),
              ),
            ...profiles.map(
              (item) => profileCard(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class AdminMarketAdsPage extends StatefulWidget {
  final String token;

  const AdminMarketAdsPage({super.key, required this.token});

  @override
  State<AdminMarketAdsPage> createState() => _AdminMarketAdsPageState();
}

class _AdminMarketAdsPageState extends State<AdminMarketAdsPage> {
  final String serverUrl = 'http://127.0.0.1:5000';

  String status = 'pending';
  bool loading = false;
  String error = '';
  List<dynamic> ads = [];

  Map<String, String> get headers => {
        'Authorization': 'Bearer ${widget.token}',
        'Content-Type': 'application/json',
      };

  @override
  void initState() {
    super.initState();
    loadAds();
  }

  Future<void> loadAds() async {
    setState(() {
      loading = true;
      error = '';
    });

    try {
      final uri = Uri.parse('$serverUrl/admin/market/ads')
          .replace(queryParameters: {'status': status});

      final response = await http.get(uri, headers: headers);

      if (response.statusCode != 200) {
        throw Exception(response.body);
      }

      final data = jsonDecode(response.body);

      if (!mounted) return;

      setState(() {
        ads = List<dynamic>.from(data);
      });
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> performAction(int id, String action) async {
    final approve = action == 'approve';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approve ? 'تأیید آگهی' : 'رد آگهی'),
        content: Text(
          approve
              ? 'این آگهی منتشر شود؟'
              : 'این آگهی رد شود؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأیید'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/admin/market/ads/$id/$action'),
        headers: headers,
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception(response.body);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'آگهی تأیید و منتشر شد' : 'آگهی رد شد',
          ),
        ),
      );

      loadAds();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا: $e')),
      );
    }
  }

  String adTypeLabel(dynamic value) {
    switch ('$value') {
      case 'sale':
        return 'آگهی فروش';
      case 'buy_request':
        return 'درخواست خرید';
      case 'custom_order':
        return 'تولید یا عرضه سفارشی';
      default:
        return '$value';
    }
  }

  String statusLabel(dynamic value) {
    switch ('$value') {
      case 'pending':
        return 'در انتظار بررسی';
      case 'approved':
        return 'تأیید شده';
      case 'rejected':
        return 'رد شده';
      case 'deleted':
        return 'حذف شده';
      default:
        return '$value';
    }
  }

  Widget adCard(Map<String, dynamic> item) {
    final id = item['id'] as int;
    final currentStatus = '${item['status'] ?? ''}';
    final images = List<dynamic>.from(item['images'] ?? []);

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${item['title'] ?? 'بدون عنوان'}',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text('نوع آگهی: ${adTypeLabel(item['ad_type'])}'),
            Text('ثبت‌کننده: ${item['full_name'] ?? '-'}'),
            Text(
              'دسته: ${item['category_name'] ?? item['category'] ?? '-'}',
            ),
            if (item['subcategory_name'] != null)
              Text('زیرشاخه: ${item['subcategory_name']}'),
            Text('قیمت: ${item['price'] ?? 'توافقی'}'),
            Text('مقدار: ${item['quantity'] ?? '-'}'),
            Text('وضعیت کالا: ${item['condition'] ?? '-'}'),
            Text('نشانی: ${item['address'] ?? '-'}'),
            Text('وضعیت: ${statusLabel(currentStatus)}'),
            if ('${item['description'] ?? ''}'.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('توضیحات: ${item['description']}'),
              ),
            if (images.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text(
                'تصاویر آگهی:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final image = Map<String, dynamic>.from(images[index]);
                    final url =
                        '$serverUrl/admin/market/images/${image['id']}/thumbnail';

                    return GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            child: InteractiveViewer(
                              child: Image.network(
                                '$serverUrl/admin/market/images/${image['id']}/original',
                                headers: headers,
                              ),
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          url,
                          headers: headers,
                          width: 110,
                          height: 110,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox(
                            width: 110,
                            child: Icon(Icons.broken_image),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (currentStatus == 'pending') ...[
              const Divider(),
              Wrap(
                spacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => performAction(id, 'approve'),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('تأیید و انتشار'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => performAction(id, 'reject'),
                    icon: const Icon(Icons.cancel),
                    label: const Text('رد آگهی'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت آگهی‌های بازار روستا'),
        backgroundColor: Colors.green.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadAds,
            icon: const Icon(Icons.refresh),
            tooltip: 'به‌روزرسانی',
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: DropdownButtonFormField<String>(
              value: status,
              decoration: const InputDecoration(
                labelText: 'فیلتر وضعیت آگهی',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('در انتظار بررسی'),
                ),
                DropdownMenuItem(
                  value: 'approved',
                  child: Text('تأیید شده'),
                ),
                DropdownMenuItem(
                  value: 'rejected',
                  child: Text('رد شده'),
                ),
                DropdownMenuItem(
                  value: 'all',
                  child: Text('همه آگهی‌ها'),
                ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => status = value);
                loadAds();
              },
            ),
          ),
          if (loading) const LinearProgressIndicator(),
          if (error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                error,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: loadAds,
              child: !loading && ads.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 100),
                        Center(child: Text('آگهی‌ای پیدا نشد')),
                      ],
                    )
                  : ListView(
                      padding: const EdgeInsets.all(12),
                      children: ads
                          .map(
                            (item) => adCard(
                              Map<String, dynamic>.from(item as Map),
                            ),
                          )
                          .toList(),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
