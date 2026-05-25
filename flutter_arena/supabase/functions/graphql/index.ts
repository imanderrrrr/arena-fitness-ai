// Arena backend — GraphQL endpoint.
//
// All app traffic (besides auth) goes through this single Edge Function.
// The function:
//   1. Extracts the user's JWT from the Authorization header.
//   2. Creates a Supabase client scoped to that JWT, so RLS policies
//      transparently enforce row-level access (defense in depth).
//   3. Serves GraphQL Yoga over the function endpoint.
//
// Authorization header is automatically validated by Supabase BEFORE the
// request reaches this function (because we deploy with verify_jwt=true).
// We still extract the user inside the function to populate the resolver
// context.

import { createSchema, createYoga } from "graphql-yoga";
import { createClient } from "@supabase/supabase-js";
import { typeDefs } from "./schema.ts";
import { resolvers, type GraphQLContext } from "./resolvers.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;

const yoga = createYoga<GraphQLContext>({
  schema: createSchema({ typeDefs, resolvers }),
  // We do path-rewriting below so this just needs to match the rewritten URL.
  graphqlEndpoint: "/graphql",
  landingPage: false,
  // GraphiQL is useful while developing. Disable in production via env if needed.
  graphiql: Deno.env.get("DISABLE_GRAPHIQL") === "true" ? false : { title: "Arena GraphQL" },
  cors: {
    origin: "*",
    credentials: true,
    methods: ["GET", "POST", "OPTIONS"],
    allowedHeaders: ["Authorization", "Content-Type", "apikey", "x-client-info"],
  },
  context: async ({ request }): Promise<GraphQLContext> => {
    const authHeader = request.headers.get("Authorization") ?? "";

    const supabase = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
      global: { headers: { Authorization: authHeader } },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    // Resolve the user from the JWT. Supabase's gateway already verified the
    // signature; here we just decode to identify the user.
    const token = authHeader.replace(/^Bearer\s+/i, "");
    if (!token) {
      return { supabase, user: null, bearerToken: null };
    }

    const { data, error } = await supabase.auth.getUser(token);
    if (error) {
      return { supabase, user: null, bearerToken: token };
    }
    return { supabase, user: data.user, bearerToken: token };
  },
});

Deno.serve(async (req) => {
  // Normalize the path so Yoga always sees `/graphql`. Supabase routes the
  // request to this function regardless of the trailing path.
  const url = new URL(req.url);
  url.pathname = "/graphql";
  const rewritten = new Request(url.toString(), req);
  return yoga.fetch(rewritten);
});
