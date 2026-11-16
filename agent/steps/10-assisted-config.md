# Step 10: Post-Boot Assisted Configuration

> Current step file. Read only this file until the step is complete.

**Customer interaction: none beyond the board IP/SSH access the customer already agreed to provide.**

**Conditional — only if the customer accepted in Step 9-c Case B.**

Once the board is up and the customer provides the IP address:

- SSH into the board and, if an active playbook applies, execute commands in its `## Board Config Steps` section in order; otherwise execute the generic provisioning/runtime steps from the skill or Agent general knowledge.
- If the `debian-boot-provisioning` skill produced `verify_runtime.sh`, run it on the board (over SSH) to check that the generic-provisioning runtime assertions hold (services active, IP effective, etc.). Items that cannot be verified without extra hardware are marked NEED_HARDWARE.
- Report the results to the customer in the conversation. Do not create a command log or validation report file.

End of workflow.
