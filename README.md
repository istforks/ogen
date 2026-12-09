# FORK OF ORIGINAL

<p align="center">
<img width="256" height="256" src="_logo/logo.svg" alt="ogen svg logo">
</p>

# ogen [![Go Reference](https://img.shields.io/badge/go-pkg-00ADD8)](https://pkg.go.dev/github.com/istforks/ogen#section-documentation) [![codecov](https://img.shields.io/codecov/c/github/ogen-go/ogen?label=cover)](https://codecov.io/gh/ogen-go/ogen) [![stable](https://img.shields.io/badge/-stable-brightgreen)](https://go-faster.org/docs/projects/status#stable)

OpenAPI v3 Code Generator for Go.

- [Getting started](https://ogen.dev/docs/intro)
- [Sample project](https://github.com/ogen-go/example)
- [Security policy](https://github.com/istforks/ogen/blob/-/SECURITY.md)
- [Telegram group `@ogen_dev`](https://t.me/ogen_dev)

# Install

```console
go install -v github.com/istforks/ogen/cmd/ogen@v1.14.0-istforks.1
```

## Prebuilt Linux tool preparation

The approved fork version is **v1.14.0-istforks.1**. The `tools` Docker target
installs that exact tagged module with Go 1.25.0 and CGO disabled, preserving
the existing image's ogen build mode. It exports `/ogen` and `/build-info.txt`.
It does not compile this checkout and relabel it as the fork release.

The existing `image_build.yml` workflow now has a **manual preparation** path:
native Linux AMD64 and ARM64 runners build the tools, check their version,
architecture and standalone linkage, and retain archives with SHA-256 checksums
as workflow artifacts. This path has read-only repository permissions and performs
no registry login, image push or GitHub Release publication. The existing tag-push
full-image release job remains separate. Do not dispatch the inherited `pkg.yml`
release workflow as a preparation command.

### Operator: prepare and download, without publishing

Run these in a **host terminal**, after the reviewed workflow/Dockerfile changes
are available on GitHub `main`. Existing GitHub CLI access is required. These
commands run the remote workflow; uncommitted local edits are not used.

```sh
gh workflow run image_build.yml --repo istforks/ogen --ref main
gh run list --repo istforks/ogen --workflow image_build.yml --event workflow_dispatch --limit 5
```

Use the matching run ID from the list in the following two commands:

```sh
gh run watch RUN_ID --repo istforks/ogen --exit-status
gh run download RUN_ID --repo istforks/ogen --pattern 'ogen-v1.14.0-istforks.1-linux-*' --dir "$HOME/Downloads/ogen-prebuilt"
```

The download contains one directory per architecture. For ARM64, verify and
extract on the host (use the corresponding `amd64` names for AMD64):

```sh
cd "$HOME/Downloads/ogen-prebuilt/ogen-v1.14.0-istforks.1-linux-arm64"
shasum -a 256 -c ogen_v1.14.0-istforks.1_linux_arm64.tar.gz.sha256
tar -xzf ogen_v1.14.0-istforks.1_linux_arm64.tar.gz
cat version.txt build-info.txt
```

These are **Linux executables**, not native macOS programs. They are intended for
matching-architecture development containers, which also supply the Go toolchain
needed for generation/import resolution. Preparation artifacts have normal Actions
retention; they are not a permanent public download or a published GHCR image.
Publishing and consumer adoption require separate approval. Consumer Dockerfiles
and their currently pinned versions are unchanged by this preparation.

### Optional local build/export

From this repository's root, this standard Docker command exports the pinned
tool for the Docker host's native Linux architecture, without publishing:

```sh
docker buildx build --target tools --output "type=local,dest=$HOME/Downloads/ogen-tools-local" .
```

The first build needs network access for the pinned compiler image and modules;
later builds reuse native Docker layers and Go cache mounts. Prefer the native
CI jobs for preparing both architectures rather than emulating an AMD64 build
on an ARM Mac. The manual publication workflow below uses the same `tools`
target and `/ogen` path; no image is published by the command above. The default
Docker target remains the existing full generator image with Go and jschemagen.

### Operator: publish the binary-only image to GHCR

The separate [publish_tools.yml](.github/workflows/publish_tools.yml) workflow
**publishes images**. It runs only by manual dispatch on this fork's `main`;
ordinary pushes, pull requests and preparation runs do not trigger it. Review
the workflow changes and make them available on GitHub `main` before using
these commands. Running a workflow uses remote files, not uncommitted edits.

The workflow builds the pinned `tools` target on native AMD64 and ARM64 runners,
reusing the preparation workflow's Docker cache. Before registry login it checks
each image's executable version, architecture, compiler, CGO mode and standalone
linkage. It pushes that exact checked image, without rebuilding it. The images
contain only `/ogen` and `/build-info.txt`; they do not contain the Go toolchain,
source code, private application files or credentials. The development container
supplies Go.

Authentication uses GitHub's automatically provided `GITHUB_TOKEN`, with
`contents: read` and `packages: write` limited to the publication jobs. No PAT or
Docker Hub account is needed. The token reference in the workflow is safe to
commit; never add token values, private configuration or workstation paths.
Checkout does not retain Git credentials, and no token is passed into the image
build. The GitHub owner must permit package creation. If an existing package
denies access, check its repository association and Actions access in GitHub;
do not work around that by committing credentials or adding a personal token.
See [GitHub's GHCR authentication guidance](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry).

Only the human operator should run these publication commands:

```sh
gh workflow run publish_tools.yml --repo istforks/ogen --ref main
gh run list --repo istforks/ogen --workflow publish_tools.yml --event workflow_dispatch --limit 5
```

Select the corresponding run ID, then monitor it:

```sh
gh run watch RUN_ID --repo istforks/ogen --exit-status
```

The architecture jobs publish `tools-v1.14.0-istforks.1-amd64` and
`tools-v1.14.0-istforks.1-arm64`. Only after both pass does the final job publish
the combined `ghcr.io/istforks/ogen:tools-v1.14.0-istforks.1` tag and record its
manifest digest in the run summary. If one architecture fails, a successful
architecture tag can exist, but the combined tag is not updated. No `latest`,
existing full-image release tag or GitHub Release is changed by this workflow.

**First publication:** a new GHCR package defaults to private even when its
source repository is public. Open the `istforks` account/organization's
**Packages → ogen → Package settings → Change visibility**, and make the package
public for anonymous downloads. Verify existing visibility instead of assuming
it from the repository. Changing visibility applies to the entire package,
including any existing full-image tags; do not expose a previously private
package without reviewing its contents.

Inspect the combined tag after publication (this does not publish anything):

```sh
docker buildx imagetools inspect ghcr.io/istforks/ogen:tools-v1.14.0-istforks.1
```

Confirm `linux/amd64` and `linux/arm64`. Consumers should pin the **combined
manifest digest** printed in the run summary, using
`ghcr.io/istforks/ogen:tools-v1.14.0-istforks.1@sha256:<actual-index-digest>`.
Replace the placeholder only with the published value; an archive checksum or
single-architecture digest is not the combined digest. Docker then selects the
matching architecture. Re-running publication may update versioned tags, so
retain the reviewed digest in consumers. Consumer adoption remains a separate
change and is not performed by this workflow.

# Usage

```go
//go:generate go run github.com/istforks/ogen/cmd/ogen --target target/dir -package api --clean schema.json
```

or using container:
```shell
docker run --rm \
  --volume ".:/workspace" \
  ghcr.io/ogen-go/ogen:latest --target workspace/petstore --clean workspace/petstore.yml
```

# Features

- No reflection or `interface{}`
  - The json encoding is code-generated, optimized and uses [go-faster/jx](https://github.com/go-faster/jx) for speed and overcoming `encoding/json` limitations
  - Validation is code-generated according to spec
- Code-generated static radix router
- No more boilerplate
  - Structures are generated from OpenAPI v3 specification
  - Arguments, headers, url queries are parsed according to specification into structures
  - String formats like `uuid`, `date`, `date-time`, `uri` are represented by go types directly
- Statically typed client and server
- Convenient support for optional, nullable and optional nullable fields
  - No more pointers
  - Generated Optional[T], Nullable[T] or OptionalNullable[T] wrappers with helpers
  - Special case for array handling with `nil` semantics relevant to specification
    - When array is optional, `nil` denotes absence of value
    - When nullable, `nil` denotes that value is `nil`
    - When required, `nil` currently the same as `[]`, but is actually invalid
    - If both nullable and required, wrapper will be generated (TODO)
- Generated sum types for oneOf
  - Primitive types (`string`, `number`) are detected by type
  - Discriminator field is used if defined in schema
  - Type is inferred by unique fields if possible
- Extra Go struct field tags in the generated types
- OpenTelemetry tracing and metrics

Example generated structure from schema:

```go
// Pet describes #/components/schemas/Pet.
type Pet struct {
	Birthday     time.Time     `json:"birthday"`
	Friends      []Pet         `json:"friends"`
	ID           int64         `json:"id"`
	IP           net.IP        `json:"ip"`
	IPV4         net.IP        `json:"ip_v4"`
	IPV6         net.IP        `json:"ip_v6"`
	Kind         PetKind       `json:"kind"`
	Name         string        `json:"name"`
	Next         OptData       `json:"next"`
	Nickname     NilString     `json:"nickname"`
	NullStr      OptNilString  `json:"nullStr"`
	Rate         time.Duration `json:"rate"`
	Tag          OptUUID       `json:"tag"`
	TestArray1   [][]string    `json:"testArray1"`
	TestDate     OptTime       `json:"testDate"`
	TestDateTime OptTime       `json:"testDateTime"`
	TestDuration OptDuration   `json:"testDuration"`
	TestFloat1   OptFloat64    `json:"testFloat1"`
	TestInteger1 OptInt        `json:"testInteger1"`
	TestTime     OptTime       `json:"testTime"`
	Type         OptPetType    `json:"type"`
	URI          url.URL       `json:"uri"`
	UniqueID     uuid.UUID     `json:"unique_id"`
}
```

Example generated server interface:

```go
// Server handles operations described by OpenAPI v3 specification.
type Server interface {
	PetGetByName(ctx context.Context, params PetGetByNameParams) (Pet, error)
	// ...
}
```

Example generated client method signature:

```go
type PetGetByNameParams struct {
    Name string
}

// GET /pet/{name}
func (c *Client) PetGetByName(ctx context.Context, params PetGetByNameParams) (res Pet, err error)
```

## Generics

Instead of using pointers, `ogen` generates generic wrappers.

For example, `OptNilString` is `string` that is optional (no value) and can be `null`.

```go
// OptNilString is optional nullable string.
type OptNilString struct {
	Value string
	Set   bool
	Null  bool
}
```

Multiple convenience helper methods and functions are generated, some of them:

```go
func (OptNilString) Get() (v string, ok bool)
func (OptNilString) IsNull() bool
func (OptNilString) IsSet() bool

func NewOptNilString(v string) OptNilString
```

## Recursive types

If `ogen` encounters recursive types that can't be expressed in go, pointers are used as fallback.

## Sum types

For `oneOf` sum-types are generated. `ID` that is one of `[string, integer]` will be represented like that:

```go
type ID struct {
	Type   IDType
	String string
	Int    int
}

// Also, some helpers:
func NewStringID(v string) ID
func NewIntID(v int) ID
```

## Extension properties

OpenAPI enables [Specification Extensions](https://spec.openapis.org/oas/v3.1.0#specification-extensions),
which are implemented as patterned fields that are always prefixed by `x-`.

### Server name

Optionally, server name can be specified by `x-ogen-server-name`, for example:

```json
{
  "openapi": "3.0.3",
  "servers": [
    {
      "x-ogen-server-name": "production",
      "url": "https://{region}.example.com/{val}/v1",
    },
    {
      "x-ogen-server-name": "prefix",
      "url": "/{val}/v1",
    },
    {
      "x-ogen-server-name": "const",
      "url": "https://cdn.example.com/v1"
    }
  ],
(...)
```

### Custom type name

Optionally, type name can be specified by `x-ogen-name`, for example:

```json
{
  "$schema": "http://json-schema.org/draft-04/schema#",
  "type": "object",
  "x-ogen-name": "Name",
  "properties": {
    "foobar": {
      "$ref": "#/$defs/FooBar"
    }
  },
  "$defs": {
    "FooBar": {
      "x-ogen-name": "FooBar",
      "type": "object",
      "properties": {
        "foo": {
          "type": "string"
        }
      }
    }
  }
}
```

### Custom field name

Optionally, type name can be specified by `x-ogen-properties`, for example:

```yaml
components:
  schemas:
    Node:
      type: object
      properties:
        parent:
          $ref: "#/components/schemas/Node"
        child:
          $ref: "#/components/schemas/Node"
      x-ogen-properties:
        parent:
          name: "Prev"
        child:
          name: "Next"
```

The generated source code looks like:

```go
// Ref: #/components/schemas/Node
type Node struct {
    Prev *Node `json:"parent"`
    Next *Node `json:"child"`
}
```

### Extra struct field tags

Optionally, additional Go struct field tags can be specified by `x-oapi-codegen-extra-tags`, for example:

```yaml
components:
  schemas:
    Pet:
      type: object
      required:
        - id
      properties:
        id:
          type: integer
          format: int64
          x-oapi-codegen-extra-tags:
            gorm: primaryKey
            valid: customIdValidator
```

The generated source code looks like:

```go
// Ref: #/components/schemas/Pet
type Pet struct {
    ID   int64     `gorm:"primaryKey" valid:"customNameValidator" json:"id"`
}
```

### Streaming JSON encoding

By default, ogen loads the entire JSON body into memory before decoding it.
Optionally, streaming JSON encoding can be enabled by `x-ogen-json-streaming`, for example:

```yaml
requestBody:
  required: true
  content:
    application/json:
      x-ogen-json-streaming: true
      schema:
        type: array
        items:
          type: number
```

### Operation groups

Optionally, operations can be grouped so a handler interface will be generated for each group of operations.
This is useful for organizing operations for large APIs.

The group for operations on a path or individual operations can be specified by `x-ogen-operation-group`, for example:

```yaml
paths:
  /images:
    x-ogen-operation-group: Images
    get:
      operationId: listImages
      ...
  /images/{imageID}:
    x-ogen-operation-group: Images
    get:
      operationId: getImageByID
      ...
  /users:
    x-ogen-operation-group: Users
    get:
      operationId: listUsers
      ...
```

The generated handler interfaces look like this:

```go
// x-ogen-operation-group: Images
type ImagesHandler interface {
    ListImages(ctx context.Context, req *ListImagesRequest) (*ListImagesResponse, error)
    GetImageByID(ctx context.Context, req *GetImagesByIDRequest) (*GetImagesByIDResponse, error)
}

// x-ogen-operation-group: Users
type UsersHandler interface {
    ListUsers(ctx context.Context, req *ListUsersRequest) (*ListUsersResponse, error)
}

type Handler interface {
    ImagesHandler
    UsersHandler
    // All un-grouped operations will be on this interface
}
```

## JSON

Code generation provides very efficient and flexible encoding and decoding of json:

```go
// Decode decodes Error from json.
func (s *Error) Decode(d *jx.Decoder) error {
	if s == nil {
		return errors.New("invalid: unable to decode Error to nil")
	}
	return d.ObjBytes(func(d *jx.Decoder, k []byte) error {
		switch string(k) {
		case "code":
			if err := func() error {
				v, err := d.Int64()
				s.Code = int64(v)
				if err != nil {
					return err
				}
				return nil
			}(); err != nil {
				return errors.Wrap(err, "decode field \"code\"")
			}
		case "message":
			if err := func() error {
				v, err := d.Str()
				s.Message = string(v)
				if err != nil {
					return err
				}
				return nil
			}(); err != nil {
				return errors.Wrap(err, "decode field \"message\"")
			}
		default:
			return d.Skip()
		}
		return nil
	})
}
```

# Links

- [Getting started](https://ogen.dev/docs/intro)
- [Sample project](https://github.com/ogen-go/example)
- [Security policy](https://github.com/istforks/ogen/blob/-/SECURITY.md)
- [Telegram chat `@ogen_dev`](https://t.me/ogen_dev)
