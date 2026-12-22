import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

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
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  final List<String> menuItems = const [
    'ثبت کسب‌وکار',
    'جست‌وجوی مشاغل',
    'دسته‌بندی مشاغل',
    'جویای کار هستم',
    'نیروی کار می‌خواهم',
    'بازار محلی',
    'خدمات و امکانات روستا',
    'مشارکت و پیشنهادهای مردمی',
    'مدیریت اطلاعات من',
    'درباره اطلس',
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F4),
        appBar: AppBar(
          title: const Text(
            'اطلس جامع مالای‌شیخ',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
          backgroundColor: const Color(0xFF145A32),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFF145A32),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                children: [
                  Icon(Icons.map, size: 55, color: Colors.white),
                  SizedBox(height: 12),
                  Text(
                    'به اطلس جامع مالای‌شیخ خوش آمدید',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'اطلس مشاغل؛ نقشه توانمندی‌ها و فرصت‌های اقتصادی روستا',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            ...menuItems.map(
              (item) => Card(
                elevation: 1,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(
                    Icons.arrow_back_ios,
                    color: Color(0xFF145A32),
                  ),
                  title: Text(
                    item,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  onTap: () {
                    if (item == 'ثبت کسب‌وکار') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const BusinessFormPage(),
                        ),
                      );
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'این بخش در حال آماده‌سازی است.',
                          ),
                        ),
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BusinessFormPage extends StatefulWidget {
  const BusinessFormPage({super.key});

  @override
  State<BusinessFormPage> createState() =>
      _BusinessFormPageState();
}

class _BusinessFormPageState extends State<BusinessFormPage> {
  final nameController = TextEditingController();
  final ownerController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final descriptionController = TextEditingController();

  String? selectedCategory;
  bool allowPhone = false;
  bool isLoading = false;

  // آدرس سرور آزمایشی روی همین گوشی
  static const String serverUrl = 'http://127.0.0.1:5000';

  final List<String> categories = [
    'کشاورزی و زراعت',
    'دامداری و دامپروری',
    'طیور و پرورش پرندگان',
    'باغداری و گلخانه',
    'صنایع غذایی و تولیدات خانگی',
    'ساختمان و مصالح ساختمانی',
    'تأسیسات، برق و لوله‌کشی',
    'تعمیرات خودرو و ماشین‌آلات',
    'خدمات فنی و مهندسی',
    'فروشگاه‌ها و بازرگانی',
    'پوشاک و خیاطی',
    'صنایع دستی و هنرهای سنتی',
    'حمل‌ونقل و خدمات خودرو',
    'پزشکی و سلامت',
    'آموزش و خدمات فرهنگی',
    'رایانه و فناوری',
    'آرایشگری و خدمات زیبایی',
    'رستوران، غذا و پذیرایی',
    'مشاغل آزاد و خدمات عمومی',
    'کارگران و نیروی کار',
    'سایر مشاغل',
  ];

  @override
  void dispose() {
    nameController.dispose();
    ownerController.dispose();
    phoneController.dispose();
    addressController.dispose();
    descriptionController.dispose();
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
    if (nameController.text.trim().isEmpty ||
        ownerController.text.trim().isEmpty ||
        phoneController.text.trim().isEmpty ||
        selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'لطفاً اطلاعات ضروری را کامل کنید.',
          ),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final response = await http
          .post(
            Uri.parse('$serverUrl/businesses'),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'name': nameController.text.trim(),
              'owner': ownerController.text.trim(),
              'phone': phoneController.text.trim(),
              'category': selectedCategory,
              'address': addressController.text.trim(),
              'description': descriptionController.text.trim(),
              'allow_phone': allowPhone,
            }),
          )
          .timeout(const Duration(seconds: 15));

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
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text('متوجه شدم'),
              ),
            ],
          ),
        );

        if (!mounted) return;
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'ثبت ناموفق بود. کد خطا: ${response.statusCode}',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'ارتباط با سرور برقرار نشد. روشن بودن سرور را بررسی کنید.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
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
          iconTheme: const IconThemeData(
            color: Colors.white,
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
              'اطلاعات کسب‌وکار خود را وارد کنید',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),

            inputField('نام کسب‌وکار', nameController),

            inputField(
              'نام و نام خانوادگی صاحب کسب‌وکار',
              ownerController,
            ),

            inputField(
              'شماره تماس',
              phoneController,
              type: TextInputType.phone,
            ),

            DropdownButtonFormField<String>(
              value: selectedCategory,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: 'دسته شغلی',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.white,
              ),
              items: categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedCategory = value;
                });
              },
            ),

            const SizedBox(height: 14),

            inputField(
              'نشانی کسب‌وکار',
              addressController,
            ),

            inputField(
              'توضیحات و خدمات کسب‌وکار',
              descriptionController,
              lines: 4,
            ),

            CheckboxListTile(
              value: allowPhone,
              onChanged: (value) {
                setState(() {
                  allowPhone = value ?? false;
                });
              },
              title: const Text(
                'با نمایش عمومی شماره تماس خود موافقم.',
              ),
              controlAffinity: ListTileControlAffinity.leading,
            ),

            const SizedBox(height: 18),

            SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: isLoading ? null : submitForm,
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
