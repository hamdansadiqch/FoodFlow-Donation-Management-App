## FoodFlow
FoodFlow is a mobile application designed for the Food Link Society, helping volunteers streamline the donation process by recording and tracking food pickups. The app reduces manual reporting, increases efficiency, and ensures that management receives accurate monthly summaries of food collected and distributed.

## Description
FoodFlow enables volunteers to:
- Record the type and weight of food donations (e.g., produce, dairy, grocery).
- Automatically generate monthly reports for Food Link staff.
- View donation summaries through an intuitive dashboard.

This system supports non-profit operations by simplifying how donations are logged and reducing administrative workload. It is built using Flutter for cross-platform compatibility and Firebase for database management and authentication.

----Features----
- Quick donation entry interface for volunteers
- Firebase-backed real-time database
- Automated report generation
- Secure user authentication
- Simple, mobile-first design for ease of use

## Badges
On some READMEs, you may see small images that convey metadata, such as whether or not all the tests are passing for the project. You can use Shields to add some to your README. Many services also have instructions for adding a badge.

## Visuals
Depending on what you are making, it can be a good idea to include screenshots or even a video (you'll frequently see GIFs rather than actual videos). Tools like ttygif can help, but check out Asciinema for a more sophisticated method.

## Installation
----Requirements----
- Flutter SDK 3.24+
- Dart SDK 3.0+
- Firebase Project (Firestore + Authentication enabled)

----Setup Steps----
Clone the repository
git clone https://gitlab.com/2025-3-CMPT385-02/foodflow.git
cd foodflow

----Install dependencies----
flutter pub get

----Connect your Firebase configuration----
Add google-services.json (Android)

## Usage
- Log in using volunteer credentials.
- Select “New Donation.”
- Input food category and weight (in kg).
- Submit — the entry is saved to Firebase.
- View aggregated data in the reports tab.

## Support
Tell people where they can go to for help. It can be any combination of an issue tracker, a chat room, an email address, etc.

## Roadmap
If you have ideas for releases in the future, it is a good idea to list them in the README.

## Contributing
Developed by Team FoodFlow as part of CMPT 385 – Introduction to Software Engineering (Trinity Western University)
Instructor: Dr. Herbert H. Tsang

Special thanks to the Food Link Society for project collaboration and support.

## Authors and acknowledgment
Projecte Manager: Matias
Backend Developer Shaurya
Frontend Developer: Hamdan
Full stack Developer Felix
UI/UX Designer: Gnana

## License
For open source projects, say how it is licensed.

## Project status
If you have run out of energy or time for your project, put a note at the top of the README saying that development has slowed down or stopped completely. Someone may choose to fork your project or volunteer to step in as a maintainer or owner, allowing your project to keep going. You can also make an explicit request for maintainers.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
