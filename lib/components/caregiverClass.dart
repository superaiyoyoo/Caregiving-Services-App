import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';

class Caregiver {
  final String? name;
  final String? location;
  final DateTime? dob;
  final int? age;
  final List<String>? jobTypes;
  final List<String>? jobCategory;
  final double? monthlySalary;
  final double? hourlySalary;
  final String? about;
  final Uint8List? profileImage;
  final String? email;
  final List<String>? availableDates;
  final List<String>? languages;
  final String? education;
  final String? gender;

  Caregiver({
    this.name,
    this.location,
    this.dob,
    this.age,
    this.jobTypes,
    this.jobCategory,
    this.monthlySalary,
    this.hourlySalary,
    this.about,
    this.profileImage,
    this.email,
    this.availableDates,
    this.languages,
    this.education,
    this.gender,
  });

  // Get the appropriate salary
  double getSalary() {
    if (jobTypes == null) return 0;
    if (jobTypes!.contains('Full Time')) return monthlySalary ?? 0;
    if (jobTypes!.contains('Part Time') || jobTypes!.contains('One Time')) return hourlySalary ?? 0;
    return 0;
  }

  static int calculateAge(DateTime dob) {
    final today = DateTime.now();
    int age = today.year - dob.year;

    if (today.month < dob.month || (today.month == dob.month && today.day < dob.day)) {
      age--;
    }

    return age;
  }

  Map<String, dynamic> toJson() {
    return {
      'full_name': name,
      'location': location,
      'dateOfBirth': dob,
      'age': calculateAge(dob as DateTime),
      'jobTypes': jobTypes,
      'jobCategory': jobCategory,
      'monthlySalary': monthlySalary,
      'hourlySalary': hourlySalary,
      'about': about,
      'email' : email,
      'profileImage': profileImage != null ? base64Encode(profileImage!) : null,
      'availabilityDates': availableDates,
      'languages': languages,
      'education': education,
    };
  }

  factory Caregiver.fromJson(Map<String, dynamic> json) {
    final dobRaw = json['dateOfBirth'];
    DateTime? dob;

    if (dobRaw is String) {
      dob = DateTime.tryParse(dobRaw);
    } else if (dobRaw is Timestamp) {
      dob = dobRaw.toDate();
    }

    return Caregiver(
      name: json['full_name'] ?? 'Unknown',
      location: json['location'] ?? 'Unknown',
      dob: dob,
      age: dob != null ? calculateAge(dob) : 0,
      email: json['email'] ?? '',
      profileImage: json['profileImage'] != null
          ? base64Decode(json['profileImage'])
          : null,
      availableDates: List<String>.from(json['availabilityDates'] ?? []),
      languages: List<String>.from(json['languages'] ?? []),
      hourlySalary: (json['hourlySalary'] ?? 0).toDouble(),
      monthlySalary: (json['monthlySalary'] ?? 0).toDouble(),
      about: json['about'] ?? '',
      jobTypes: List<String>.from(json['jobTypes'] ?? []),
      jobCategory: List<String>.from(json['careProvided'] ?? []),
      education: json['education'] ?? '',
      gender: json['gender'] ?? '',
    );
  }

  factory Caregiver.fromMap(Map<String, dynamic> map) {
    final dobStr = map['dateOfBirth'];
    final DateTime? dob = dobStr != null ? DateTime.tryParse(dobStr) : null;

    return Caregiver(
      name: map['full_name'] ?? '',
      location: map['location'] ?? '',
      dob: dob,
      age: dob != null ? calculateAge(dob) : 0,
      monthlySalary: (map['monthlySalary'] ?? 0).toDouble(),
      hourlySalary: (map['hourlySalary'] ?? 0).toDouble(),
      jobTypes: List<String>.from(map['jobTypes'] ?? []),
      jobCategory: List<String>.from(map['jobCategory'] ?? []),
      profileImage: map['profileImage'] != null
          ? base64Decode(map['profileImage'])
          : null,
      email: map['email'] ?? '',
      about: map['about'] ?? '',
      availableDates: List<String>.from(map['availabilityDates'] ?? []),
      languages: List<String>.from(map['languages'] ?? []),
      education: map['education'] ?? '',
      gender: map['gender'] ?? '',
    );
  }

}