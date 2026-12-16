/// Local analysis snapshots and lifecycle support.
///
/// Copyright (C) 2026, Software Innovation Institute, ANU
///
/// Licensed under the GNU General Public License, Version 3 (the "License");
///
/// License: https://opensource.org/license/gpl-3-0
//
// This program is free software: you can redistribute it and/or modify it under
// the terms of the GNU General Public License as published by the Free Software
// Foundation, either version 3 of the License, or (at your option) any later
// version.
//
// This program is distributed in the hope that it will be useful, but WITHOUT
// ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS
// FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License along with
// this program. If not, see <https://opensource.org/license/gpl-3-0>.

library;

import 'package:solidpod/solidpod.dart'
    show
        PathType,
        ResourceContentType,
        ResourceStatus,
        checkResourceStatus,
        createResource,
        deleteFile,
        genAclTurtle,
        getDirUrl,
        getResourcesInContainer,
        readPod,
        writePod;

import 'package:healthpod/utils/get_feature_path.dart';

/// Boundary mocked by tests. All URLs are pinned to the operation's owner.
abstract class LocalModelPod {
  Future<String> directory(String folder, String user);
  Future<bool> exists(String url);
  Future<void> createPrivateDirectory(String url, String user);
  Future<List<String>> list(String url);
  Future<String> read(String url, String user);
  Future<void> writeEncrypted(String url, String content, String user);
  Future<void> delete(String url);
}

typedef LocalModelWriter = Future<void> Function(
  String path,
  String content, {
  bool encrypted,
  bool createAcl,
  bool overwrite,
  PathType pathType,
  String? inheritKeyFrom,
  String? ownerWebId,
});

class SolidLocalModelPod implements LocalModelPod {
  SolidLocalModelPod({LocalModelWriter? write}) : _write = write ?? writePod;
  final LocalModelWriter _write;
  @override
  Future<String> directory(String folder, String user) =>
      getDirUrl(getFeaturePath(folder), webId: user);

  @override
  Future<bool> exists(String url) async {
    final status = await checkResourceStatus(url, isFile: !url.endsWith('/'));
    if (status == ResourceStatus.exist) return true;
    if (status == ResourceStatus.notExist) return false;
    throw StateError('Pod resource status unavailable');
  }

  @override
  Future<void> createPrivateDirectory(String url, String user) async {
    await createResource(
      url,
      isFile: false,
      contentType: ResourceContentType.directory,
      replaceIfExist: false,
    );
    // Default ACL: only the owner, no public or third-party grant. Do not
    // replace ACLs on existing folders and never inherit observation keys.
    final acl = await genAclTurtle(url, externalWebId: user, isFile: false);
    await createResource('$url.acl', content: acl, replaceIfExist: false);
  }

  @override
  Future<List<String>> list(String url) async =>
      (await getResourcesInContainer(url)).files;

  @override
  Future<String> read(String url, String user) =>
      readPod(url, pathType: PathType.absoluteUrl, ownerWebId: user);

  @override
  Future<void> writeEncrypted(String url, String content, String user) =>
      _write(
        url,
        content,
        pathType: PathType.absoluteUrl,
        ownerWebId: user,
        encrypted: true,
        createAcl: true,
        overwrite: false,
      );

  @override
  Future<void> delete(String url) => deleteFile(fileUrl: url);
}
