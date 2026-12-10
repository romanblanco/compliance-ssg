# compliance-ssg

Image to serve SCAP compliance content (datastreams and Ansible playbooks) from an NGINX HTTP server. Content is generated from the upstream [ComplianceAsCode/content](https://github.com/ComplianceAsCode/content) repository.

The support matrix lists the RHEL 8, 9 and 10 minor versions in the internal
catalog. Each minor uses the same upstream datastream for its major version.
Only the configured upstream SSG version is included; scanners using older SSG
versions need matching datastreams before their reports can be imported.
Upstream and downstream content can also differ even when their versions match.
RHEL 6 and 7 are not included because the current upstream release does not
provide their content. Minor versions absent from the matrix are not supported.

The catalog lists Fedora 45 with the `standard` profile, using the upstream
Fedora datastream. Fedora's major-only version uses `.0` as an internal
sentinel. `content/ssg-fedora-content.yaml` records upstream CPE references;
those references alone do not imply support for other releases or profiles.
Fedora remediation playbooks are not advertised in the Ansible task catalog.

The goal is to support at least the latest stable Fedora release. Add newer
releases to the catalog manually after reviewing the datastream, applicable
profiles, backend compatibility and scan results. Change the catalog
`revision` whenever its entries change so the backend imports the update.

Deploy a Fedora-capable compliance-backend before deploying a catalog that
advertises Fedora. The current prototype supports only one Fedora release per
benchmark/version; review the backend model before advancing the catalog.

### Generating content

Run the generation script to download and build content from ComplianceAsCode/content into the local `content` directory:

```
./src/generate_content.sh
```

#### Building the HTTP server and bundling the content to serve

If you need to manually bundle the content to serve, simply use the Dockerfile.
This build essentially copies the `content` directory into the image and
configures nginx to serve it.

```
podman build -t compliance-ssg .
```

There are several build arguments available, which can be specified with `--build-arg`.

- `CONTENT` The directory to be copied and served by nginx (default: `content`)
- `REVISION` The upstream git reference (default: `''`)

For `src/content.Dockerfile`, `RHEL_VERSIONS` selects the RHEL products and
`EXTRA_PRODUCTS` selects additional upstream products (default: `fedora`).

### Run

To run locally:

```
podman run -d --name compliance-ssg-playbooks -p 8080:8080 compliance-ssg
```
