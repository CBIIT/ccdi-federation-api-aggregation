# syntax=docker/dockerfile:1
# If you need more help, visit the Dockerfile reference guide at
# https://docs.docker.com/engine/reference/builder/

#ARG NODE_VERSION=26.15.0

#FROM node:${NODE_VERSION}-alpine3.25
FROM node:26.15.0-alpine3.25 AS fnl_base_image

## Update Alpine
RUN apk update && apk upgrade --no-cache
RUN apk update && apk upgrade --no-cache openssl libssl3 libcrypto3

## Update Alpine openssl
# Dynamically pulls the latest, patched version (3.5.7-r0 or newer)
# RUN apk update && apk upgrade --no-cache openssl libcrypto3 libssl3

# RUN apk update && apk upgrade zlib

# ENV federation_apis=${federation_apis}

# Use production node environment by default.
ENV NODE_ENV=production
ENV NEW_RELIC_NO_CONFIG_FILE=true
ENV NEW_RELIC_DISTRIBUTED_TRACING_ENABLED=true
ENV NEW_RELIC_LOG=stdout

WORKDIR /usr/src/app
ENV NPM_VERSION=12.2.3
RUN npm install -g npm@${NPM_VERSION}
RUN npm install -g glob@15.0.3
RUN npm install -g tar@8.1.7
RUN npm install -g minimatch@11.0.12

# Download dependencies as a separate step to take advantage of Docker's caching.
# Leverage a cache mount to /root/.npm to speed up subsequent builds.
# Leverage a bind mounts to package.json and package-lock.json to avoid having to copy them into
# into this layer.
RUN --mount=type=bind,source=package.json,target=package.json \
    --mount=type=bind,source=package-lock.json,target=package-lock.json \
    --mount=type=cache,target=/root/.npm \
    npm ci --omit=dev

# Remove npm packages after the application Clean Install
RUN npm r -g npm

## Below to update npm modules option
## Install node_modules into the local project, the latest version
#RUN npm install npm
## Replace modules in npm
#RUN rm -rf /usr/local/lib/node_modules/npm
## Remove modules from the local project
#RUN mv node_modules/npm /usr/local/lib/node_modules/npm

# Copy the rest of the source files into the image.
COPY --chown=node . .
RUN chmod +x serverForApi.js

# Expose the port that the application listens on.
EXPOSE 3000

# Run the application as a non-root user.
USER node

# Run the application.
CMD node serverForApi.js
