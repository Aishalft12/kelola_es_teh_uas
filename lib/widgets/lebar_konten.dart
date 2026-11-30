import 'package:flutter/material.dart';

/// Membatasi lebar isi halaman (Minggu 12).
/// Di ponsel hasilnya tetap lebar penuh; di browser lebar, isi berhenti di
/// [lebarMaks] dan berada di tengah atas sehingga tetap nyaman dibaca.
class LebarKonten extends StatelessWidget {
  const LebarKonten({super.key, required this.child, this.lebarMaks = 900});

  final Widget child;
  final double lebarMaks;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: lebarMaks),
          child: child,
        ),
      );
}
