#!/bin/bash
set -e

if [[ -z "$USER_NAME" ]]; then
  echo error: empty USER_NAME
  exit 1
fi
if [[ -z "$PASSWORD" ]]; then
  echo error: empty PASSWORD
  exit 1
fi
if [[ -z "$GPG_PASSPHRASE" ]]; then
  echo error: empty PASSPHRASE
  exit 1
fi
if [[ -z "$VERSION" ]]; then # TODO: derive from build.gradle
  echo error: empty VERSION
  exit 1
fi

#TODO: ensure we're at the root of the repo
#TODO: ensure the version is ok and tag and push the tag
gradle clean build # generates artefacts in build/libs
gradle generatePomFileForMavenPublication # generates pom in build/publications/maven/pom-default.xml
for FILE in build/libs/*jar; do
  gpg -ab --batch --passphrase "$GPG_PASSPHRASE" "$FILE"
done

POM_FILE=build/publications/maven/jISO8601-"$VERSION".pom

mv build/publications/maven/pom-default.xml $POM_FILE
md5sum < "$POM_FILE" | cut -d' ' -f1 > "$POM_FILE".md5
sha1sum < "$POM_FILE" | cut -d' ' -f1 > "$POM_FILE".sha1
gpg -ab --batch --passphrase "$GPG_PASSPHRASE" "$POM_FILE"


TEMP_DIR=temp_for_upload_to_mvn_central
rm -rf "$TEMP_DIR"
FULL_TEMP_DIR="$TEMP_DIR/fr/turri/jISO8601/$VERSION"
mkdir -p "$FULL_TEMP_DIR"
cp build/libs/* "$FULL_TEMP_DIR"
cp build/publications/maven/* "$FULL_TEMP_DIR"

pushd "$TEMP_DIR"
BUNDLE=bundle-"$VERSION".tar.gz
tar zcf "$BUNDLE" fr



TOKEN=$(echo -n "$USER_NAME:$PASSWORD" | base64)

curl \
  -H "Authorization: Bearer $TOKEN" \
  --form bundle=@"$BUNDLE" \
  -XPOST 'https://central.sonatype.com/api/v1/publisher/upload?publishingType=AUTOMATIC'
