FROM node:24.24.0-alpine3.24 AS dependencies
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund \
    && mkdir -p /runtime-data/tickets-pdf

FROM alpine:3.24
RUN apk add --no-cache 'libstdc++>=15' 'busybox>=1.37.0-r32' 'busybox-binsh>=1.37.0-r32' \
    'ssl_client>=1.37.0-r32' 'zlib>=1.4-r0' 'libcrypto3>=3.5.10-r0' 'libssl3>=3.5.10-r0'
COPY --from=dependencies /usr/local/bin/node /nodejs/bin/node
WORKDIR /app
ENV NODE_ENV=production

COPY --from=dependencies /app/node_modules/ ./node_modules/
COPY package.json ./
COPY src/ ./src/
COPY scripts/service.ts ./scripts/service.ts
COPY contracts/openapi.yaml ./contracts/openapi.yaml
COPY migrations/ ./migrations/
COPY --from=dependencies --chown=1000:1000 /runtime-data/ ./.local/

# Coincide con el propietario de .env y los montajes locales de testing.
USER 1000:1000
EXPOSE 3005
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
    CMD ["/nodejs/bin/node", "-e", "try { process.loadEnvFile('/app/.env') } catch (error) { if (error.code !== 'ENOENT') throw error }; fetch('http://127.0.0.1:'+process.env.PORT+'/health',{signal:AbortSignal.timeout(4000)}).then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"]

ENTRYPOINT ["/nodejs/bin/node"]
CMD ["scripts/service.ts", "serve"]
