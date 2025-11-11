// lib/models/person.dart
class Person {
  final String docId;
  final String fullName;
  final String idNumber;
  final String crimeType;

  Person({required this.docId, required this.fullName, required this.idNumber, required this.crimeType});

  factory Person.fromDoc(dynamic doc) {
    final data = doc.data();
    return Person(
      docId: doc.id,
      fullName: data['fullName'] ?? '',
      idNumber: data['idNumber'] ?? '',
      crimeType: data['crimeType'] ?? '',
    );
  }
}
