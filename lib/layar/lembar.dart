import 'package:material_ui/material_ui.dart';

import '../tema.dart';

Future<T?> bukaLembar<T>(BuildContext context, String judulnya, Widget isinya) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Warna.dasar,
      barrierColor: const Color(0xA8081C17),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 28 + MediaQuery.viewInsetsOf(c).bottom),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB5C8BE),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(judulnya, style: judul(24)),
              const SizedBox(height: 18),
              isinya,
            ],
          ),
        ),
      ),
    );
