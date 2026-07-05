# syntax=docker/dockerfile:1.7

FROM node:22-bookworm-slim AS base
ENV PNPM_HOME="/pnpm"
ENV PATH="$PNPM_HOME:$PATH"
WORKDIR /app
RUN corepack enable && corepack prepare pnpm@11.7.0 --activate

FROM base AS deps
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

FROM deps AS builder
ARG NEXT_PUBLIC_LAN_PORT=13001
ENV NEXT_TELEMETRY_DISABLED=1
ENV NEXT_PUBLIC_LAN_PORT=$NEXT_PUBLIC_LAN_PORT
COPY . .
RUN pnpm build

FROM base AS runner
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV WEB_PORT=13000
ENV LAN_PORT=13001
ENV ENABLE_LAN_RELAY=true

COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --prod --frozen-lockfile && pnpm store prune

COPY --from=builder /app/.next ./.next
COPY --from=builder /app/public ./public
COPY --from=builder /app/next.config.mjs ./next.config.mjs
COPY --from=builder /app/script/lan-server.mjs ./script/lan-server.mjs
COPY --from=builder /app/script/docker-start.mjs ./script/docker-start.mjs

RUN chown -R node:node /app
USER node

EXPOSE 13000 13001

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 CMD node -e "const p=process.env.WEB_PORT||13000;fetch('http://127.0.0.1:'+p+'/api/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"

CMD ["node", "script/docker-start.mjs"]
