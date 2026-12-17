# Runner image for the homelab ARC scale set (homelab-infra platform/sandbox-arc). The official
# actions-runner image carries only the runner, the docker CLI, curl, jq, git and unzip; this adds the
# toolchains homelab jobs need, so jobs do not download them over the flaky WAN on every run. Unused
# images are reclaimed by kubelet's image GC, which a node-local tool cache would not be.
# Anything a job needs at a specific version still comes from actions/setup-* in that job.
FROM docker.io/library/node:26-bookworm-slim@sha256:4a5807762790d6e489c993634938788d597859e636be4c5219f4f3690119ba2f AS node

FROM ghcr.io/actions/actions-runner:2.339.1@sha256:c42d2486c3e48af611257202bf1616cceaa916d5b56d5a1c84a5a138d206e84f
LABEL org.opencontainers.image.source=https://github.com/ddupan/arc-runner-image

USER root
# Python for the TechDocs/mkdocs, Ansible and scripting jobs; zip/xz/make for release builds.
RUN apt-get update \
    && apt-get install -y --no-install-recommends python3 python3-venv python3-pip python3-yaml \
       zip xz-utils make \
    && rm -rf /var/lib/apt/lists/*
# Node.js with npm/npx, as the official node image lays it out (Ubuntu's nodejs is 18).
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
# Node 25+ no longer ships corepack, and jobs run `corepack enable` for yarn/pnpm: install it from npm.
# renovate: datasource=npm depName=corepack
ARG COREPACK_VERSION=0.37.0
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
    && npm install -g --no-fund --no-audit "corepack@${COREPACK_VERSION}" \
    && corepack enable \
    && node --version && npm --version && python3 --version

USER runner
