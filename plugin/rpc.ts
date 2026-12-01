import { Rpc } from "@opencode/plugin/rpc"

const Result = {
  type: "object",
  properties: {
    running: { type: "boolean" },
    detail: { type: "string" },
  },
  required: ["running", "detail"],
  additionalProperties: false,
}

export const CloudGX = Rpc.define({
  id: "cloudgx",
  methods: {
    status: {
      input: { type: "object", additionalProperties: false },
      output: Result,
    },
    start: {
      input: { type: "object", additionalProperties: false },
      output: Result,
    },
    image: {
      input: { type: "object", additionalProperties: false },
      output: Result,
    },
  },
  events: {},
})
