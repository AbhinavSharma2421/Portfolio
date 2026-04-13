const revealElements = document.querySelectorAll(
  ".hero-copy, .hero-card, .section-heading, .panel, .project-card, .footer"
);
const prefersReducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;

const observer = prefersReducedMotion
  ? null
  : new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            entry.target.classList.add("visible");
            observer.unobserve(entry.target);
          }
        });
      },
      {
        threshold: 0.16,
        rootMargin: "0px 0px -8% 0px",
      }
    );

revealElements.forEach((element) => {
  element.classList.add("reveal");
  element.style.setProperty("--reveal-delay", `${(Array.from(revealElements).indexOf(element) % 4) * 70}ms`);

  if (prefersReducedMotion) {
    element.classList.add("visible");
    return;
  }

  observer.observe(element);
});

const form = document.querySelector("[data-web3forms]");
const thankYouPanel = document.querySelector("#thank-you");

form?.addEventListener("submit", async (event) => {
  event.preventDefault();

  const endpoint = form.getAttribute("action");
  const button = form.querySelector("button");
  const status = form.querySelector(".form-status");
  const originalText = button.textContent;

  if (!endpoint) {
    status.textContent = "Contact form endpoint is missing.";
    status.dataset.state = "error";
    return;
  }

  button.textContent = "Sending...";
  button.disabled = true;
  status.textContent = "";
  status.dataset.state = "";

  try {
    const response = await fetch(endpoint, {
      method: "POST",
      body: new FormData(form),
      headers: {
        Accept: "application/json",
      },
    });

    if (!response.ok) {
      throw new Error("Form submission failed");
    }

    const result = await response.json();

    if (!result.success) {
      throw new Error("Form submission failed");
    }

    form.reset();
    status.textContent = "Thanks for reaching out. Your message has been sent successfully.";
    status.dataset.state = "success";
    if (thankYouPanel) {
      thankYouPanel.hidden = false;
      thankYouPanel.classList.add("reveal");
      thankYouPanel.classList.add("visible");
      window.location.hash = "thank-you";
      thankYouPanel.scrollIntoView({ behavior: "smooth", block: "start" });
    }
  } catch (error) {
    status.textContent = "Unable to send the message right now. Please try again or contact by email.";
    status.dataset.state = "error";
  } finally {
    button.textContent = originalText;
    button.disabled = false;
  }
});
