import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:toukh_provider/core/media/picked_media.dart';
import 'package:toukh_provider/core/media/safe_image_pick.dart';
import 'package:toukh_provider/core/storage/media_upload_service.dart';
import 'package:toukh_provider/di/service_locator.dart';
import 'package:toukh_provider/features/auth/cubit/auth_cubit.dart';
import 'package:toukh_ui/toukh_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// The pharmacy's own offers (photo, name, price, dates). Customers order
/// them from the pharmacy's page; the request arrives with the offer price.
class PharmacyOffersScreen extends StatelessWidget {
  const PharmacyOffersScreen({super.key});

  static PharmacyOfferMedia media() {
    final upload = getIt<MediaUploadService>();
    return PharmacyOfferMedia(
      pick: (context) async {
        final file = await pickImageFromSource(context, ImageSource.gallery);
        return file?.bytes;
      },
      upload: (bytes, objectPath) async {
        final m = await upload.uploadImage(
          source: PickedMedia(bytes: bytes, name: 'offer.jpg'),
          objectPath: objectPath,
        );
        return (url: m.url, fileId: m.fileId, fileName: m.fileName);
      },
      delete: (image) => upload.deleteImage(
        UploadedMedia(
          url: image.url,
          fileName: image.fileName,
          fileId: image.fileId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    if (auth is! Authenticated) return const SizedBox.shrink();
    final providerId = auth.profile.uid;
    final store = PharmacyOffersStore(getIt<FirebaseFirestore>());
    final media = PharmacyOffersScreen.media();
    return Scaffold(
      appBar: AppBar(title: Text(ToukhDealStrings.pharmacyOffersTitle.tr)),
      body: PharmacyOffersManager(
        providerId: providerId,
        store: store,
        media: media,
        createdBy: 'provider',
        padding: AppSizes.screenPadding,
      ),
      floatingActionButton: PharmacyOffersAddButton(
        providerId: providerId,
        store: store,
        media: media,
        createdBy: 'provider',
      ),
    );
  }
}
