# DIAMY API for calca (Cloudflare Workers AI)

## Deploy
1. Create a Cloudflare account and open Workers & Pages.
2. Create a Worker named `calca-diamy`.
3. Enable Workers AI for the account.
4. From this folder, install Wrangler and deploy:
   `npm install -g wrangler`
   `wrangler login`
   `wrangler deploy`
5. The Worker URL will look like `https://calca-diamy.<your-subdomain>.workers.dev`.
6. Paste that URL into calca's DIAMY settings.

The Worker uses the Workers AI binding and `@cf/openai/gpt-oss-20b`.
Cloudflare Free includes 10,000 Neurons/day; this is a daily quota, not unlimited usage.
