import 'package:flutter/material.dart';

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
        fontFamily: 'Arial',
        scaffoldBackgroundColor: const Color(0xFFF5F7F4),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF145C3A),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  final List<Map<String, dynamic>> items = const [
    {'icon': Icons.store, 'title': 'ثبت کسب‌وکار'},
    {'icon': Icons.search, 'title': 'جست‌وجوی مشاغل'},
    {'icon': Icons.category, 'title': 'دسته‌بندی مشاغل'},
    {'icon': Icons.person_search, 'title': 'جویای کار هستم'},
    {'icon': Icons.business_center, 'title': 'نیروی کار می‌خواهم'},
    {'icon': Icons.shopping_bag, 'title': 'بازار محلی'},
    {'icon': Icons.location_city, 'title': 'خدمات و امکانات روستا'},
    {'icon': Icons.record_voice_over, 'title': 'مشارکت و پیشنهادهای مردمی'},
    {'icon': Icons.account_circle, 'title': 'مدیریت اطلاعات من'},
    {'icon': Icons.info_outline, 'title': 'درباره اطلس'},
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF145C3A),
          foregroundColor: Colors.white,
          title: const Text(
            'اطلس جامع مالای‌شیخ',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF145C3A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.map,
                      color: Color(0xFFE6C875),
                      size: 55,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'به اطلس مالای‌شیخ خوش آمدید',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'نقشه توانمندی‌ها و فرصت‌های اقتصادی روستا',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'خدمات اطلس',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF145C3A),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: items.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                ),
                itemBuilder: (context, index) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            '${items[index]['title']}؛ به‌زودی فعال می‌شود.',
                          ),
                        ),
                      );
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE2E9E2),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            items[index]['icon'] as IconData,
                            size: 34,
                            color: const Color(0xFF145C3A),
                          ),
                          const SizedBox(height: 9),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                            ),
                            child: Text(
                              items[index]['title'] as String,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),
              const Text(
                'مالای‌شیخ؛ سرزمین توانمندی‌ها و فرصت‌ها',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color(0xFF145C3A),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
            ],
          ),
        ),
      ),
    );
  }
}
