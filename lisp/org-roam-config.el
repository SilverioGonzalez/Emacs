;;; org-roam-config.el --- Creative development and construction -*- lexical-binding: t; -*-

(defvar my/org-roam-directory (expand-file-name "roam" "~/org")
  "Root directory for org-roam notes, kept separate from `org-agenda-files'.")

(defvar my/org-roam-db-location
  (expand-file-name "org-roam.db" user-emacs-directory)
  "SQLite database path for org-roam.")

(defun my/org-roam-ensure-directory ()
  "Create `my/org-roam-directory' if missing."
  (unless (file-directory-p my/org-roam-directory)
    (make-directory my/org-roam-directory t)))

(use-package org-roam
  :ensure t
  :init
  (my/org-roam-ensure-directory)
  (setq org-roam-directory (file-truename my/org-roam-directory)
        org-roam-db-location my/org-roam-db-location
        org-roam-node-display-template
        (concat "${title:*} " (propertize "${tags:24}" 'face 'org-tag)))

  :bind (("C-c n f" . org-roam-node-find)
         ("C-c n i" . org-roam-node-insert)
         ("C-c n c" . org-roam-capture)
         ("C-c n b" . org-roam-buffer-toggle))

  :config
  (setq org-roam-capture-templates
        '(("i" "Thought / Observation" plain
           "* Thought / Observation
What have I been thinking about or noticing?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :develop:thought:\n\n")
           :unnarrowed t)

          ("q" "Quote / Paraphrase" plain
           "* Source
Author:
Title:
Page / Location:

* Quote / Paraphrase

* My Thoughts\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :develop:quote:\n\n")
           :unnarrowed t)

          ("c" "Conceptual Exploration" plain
           "* Starting Point
What idea, question, experience, observation, or text prompted this exploration?

* Exploration
What does this idea suggest?
What are its implications?
How might it connect to other ideas, experiences, or areas of inquiry?

* Tensions and Complications
What questions or contradictions emerge?
What challenges my initial understanding?
What might I be overlooking?

* Possible Directions
What might be worth investigating or developing further?

* Open Questions
What remains unresolved?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :develop:conceptual:\n\n")
           :unnarrowed t)

          ("f" "Fictional Exploration" plain
           "* Starting Point
What image, situation, person, question, or possibility am I beginning with?

* Imaginative Exploration
What might be happening here?
What could be true about this person, place, or situation?
What unexpected possibilities emerge as I follow the idea?

* People and Circumstances
Who might be involved?
What are their circumstances, relationships, and social positions?
What expectations, obligations, or dependencies shape their interactions?
What might they be experiencing?

* Tensions and Possibilities
What contradictions, uncertainties, or interesting complications emerge?
What might happen?
What makes these possibilities interesting?

* Further Exploration
What else might be worth imagining?
Where could this idea lead?

* Open Questions
What remains unexplored?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :develop:fiction:\n\n")
           :unnarrowed t)

          ("p" "Poetic Exploration" plain
           "* Starting Point
What image, moment, memory, impression, or experience am I beginning with?
What draws my attention to it?

* Experience
What is present in this experience?
What do I see, hear, feel, remember, or imagine?
What is its emotional or sensory character?

* Associations
What does this experience bring to mind?
What memories, images, feelings, or unexpected connections emerge?
Where does my imagination take me?

* Language
What words, phrases, images, or rhythms seem connected to this experience?
How might language express, complicate, or transform it?
What sounds, textures, or patterns seem worth following?

* Further Exploration
What happens when I follow these associations?
What unexpected meanings or images emerge?
What might I discover by staying with this experience?

* Open Questions
What remains unexplored?
What images, language, or associations might be worth returning to?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :develop:poetic:\n\n")
           :unnarrowed t)

          ("s" "Setting Outline" plain
           "* Identity
What is this place?
What makes it distinctive?
What kind of place is it physically, socially, and culturally?

* Physical Environment
What does the place look, sound, smell, and feel like?
What are its important features, spaces, and boundaries?
How do people move through and use it?

* Social Environment
Who lives, works, or spends time here?
How is everyday life organized?
What relationships, customs, expectations, and divisions shape the place?

* History and Memory
What has happened here?
What traces of the past remain?
What stories do people tell about the place, and what might they conceal or forget?

* Atmosphere
What feeling does the place evoke?
Does that atmosphere change depending on who experiences it, or when?

* Relationship to Characters
How does this place shape the people who inhabit it?
What does it make possible, difficult, ordinary, or forbidden?
How do particular characters feel about it?

* Dramatic Possibilities
What kinds of encounters, conflicts, or events might naturally arise here?
What tensions are built into the place itself?

* Open Questions
What remains unexplored?
What details or relationships might be worth developing?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:setting:\n\n")
           :unnarrowed t)

          ("d" "Setting Development" plain
           "* Context
What setting or aspect of a setting am I exploring?
Link to the relevant Setting document.

* Starting Point
What prompted this exploration?
What detail, question, image, or possibility am I beginning with?

* Exploration
What is this place like?
How does this aspect of the place work?
What details, relationships, histories, or conditions might be important?

* People and Place
Who is affected by this aspect of the setting?
How do people experience, use, shape, or respond to it?

* Possibilities
What does this suggest about the place?
What conflicts, encounters, relationships, or events might emerge from it?

* Open Questions
What remains uncertain?
What else might be worth exploring?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:setting:development:\n\n")
           :unnarrowed t)

          ("h" "Character Development" plain
           "* Context
What character am I developing?
Link to the relevant story, premise, fictional exploration, or other character document.

* Starting Point
What prompted this exploration?
What do I already know or imagine about this person?
What aspect of their character am I interested in developing?

* Orientation Toward Life
How does this person understand the world and their place in it?
What do they value, believe, desire, or take for granted?
What do they expect from life and other people?

* Desires and Motivations
What do they want?
Why do it matter to them?
What do they pursue, avoid, protect, or long for?
Are there desires they don't fully recognize?

* Temperament and Disposition
How do they behave in ordinary circumstances?
What habits, preferences, mannerisms, and peculiarities distinguish them?
How do they think, speak, and respond to the world around them?

* Self-Understanding and Contradictions
How do they see themselves?
What might they misunderstand about themselves?
Where do their beliefs, desires, and actions conflict?
What vulnerabilities or insecurities might they conceal?

* Relationships and Social Self
How do they relate to other people?
How do they present themselves, and how might others perceive them?
What changes in their behavior across different relationships and circumstances?

* History and Formation
What experiences have shaped this person?
What relationships, losses, successes, or disappointments have influenced them?
What have they learned from those experiences, rightly or wrongly?

* Story Possibilities
What circumstances might challenge their assumptions or desires?
What conflicts, choices, or changes might reveal something important about them?

* Open Questions
What don't I understand about this person yet?
What else might be worth developing?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:character:\n\n")
           :unnarrowed t)

          ("r" "Story Premise" plain
           "* Starting Point
What idea, situation, character, or possibility is this story developing?

* Central Situation
What is happening? Who is involved, and what makes this situation significant?

* Character and Desire
Whose story is this? What do they want, and why does it matter to them?

* Central Conflict
What stands between the character and what they want?
What competing desires, obligations, beliefs, or circumstances make the situation difficult?

* Dramatic Possibilities
What might happen as a result of this situation?
What choices, complications, or consequences could develop?

* Underlying Concerns
What human questions, tensions, or ideas does this story engage?

* Possible Story Movement
What might change between the beginning and the end?
What could the character discover, lose, achieve, or become?

* Open Questions
What haven't I figured out yet?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:story:premise:\n\n")
           :unnarrowed t)

          ("o" "Story Outline" plain
           "* Story Premise
Link to the corresponding Story Premise document.

* Beginning
What is the character's initial situation?
What establishes their ordinary world, desires, and circumstances?
What event or development disrupts that situation?

* Developing Action
What does the character do in response?
What complications arise?
How do the character's actions change the situation?
What makes the original problem increasingly difficult?

* Major Turning Points
What important developments redirect the story?
What decisions, discoveries, or events change its direction?

* Crisis and Climax
What decisive confrontation or choice brings the central conflict to a head?
What is at stake?
What does the character ultimately do?

* Resolution
What are the consequences?
How has the situation changed?
What has the character gained, lost, or come to understand?

* Structural Questions
What feels underdeveloped?
Where does the story lose momentum?
What developments feel unmotivated or contrived?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:story:outline:\n\n")
           :unnarrowed t)

          ("n" "Narrative Development" plain
           "* Context
What part of the story am I developing?
Link to the relevant premise, outline, character, or setting.

* Starting Situation
What is happening?
Who is involved?
What has brought them to this situation?

* Dramatic Engine
What does each character want in this situation?
Why do they want it?
What stands in the way?
Who or what opposes them, and why?
What happens if they don't get what they want?

* Action and Reaction
What does the character do to pursue their desire?
How do others respond?
What unexpected resistance, complication, or discovery emerges?
How does the character respond to that?

* Choices and Consequences
What decisions must be made?
What does the character risk or sacrifice?
How do their actions make the situation better, worse, or different?
What new problem or possibility emerges?

* Development
How might this situation unfold?
What alternative developments are possible?
What might happen next, and why?

* Dramatic Function
What does this development contribute to the larger story?
Does it advance the action, deepen a character, change a relationship, or redirect the story?

* Open Questions
What remains unresolved?
What needs further exploration?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:story:narrative:\n\n")
           :unnarrowed t)

          ("e" "Essay Development" plain
           "* Context
What essay or subject am I developing?
Link to the relevant essay outline or source material, if applicable.

* Starting Point
What prompted this exploration?
What detail, question, image, or possibility am I beginning with?

* Concrete Experience
What particular moment, scene, conversation, image, memory, or physical detail is involved?
What actually happened?
What can I observe or recall without yet explaining its significance?

* Assumptions and Perspectives
What assumptions or conventional understandings surround this subject?
How do different people understand or experience it?
Where might those perspectives fall short or conflict with lived experience?

* Deeper Exploration
What human, philosophical, theological, or cultural questions emerge?
What connections, interpretations, or implications might be worth following?
What does this material reveal or complicate?

* Tensions and Complications
What challenges my developing understanding?
What contradictions or competing perspectives need consideration?
Where might I be mistaken, implicated, or uncertain?

* Material and Fragments
What observations, images, arguments, memories, research, or passages might belong in the essay?
What language or particular formulations do I want to preserve?

* Further Exploration
What else might be worth investigating?
What questions or ideas have emerged that deserve their own exploration?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:essay:development:\n\n")
           :unnarrowed t)

          ("a" "Essay Outline" plain
           "* Central Concern
What is this piece fundamentally concerned with?
What question, tension, experience, or idea holds it together?
What am I trying to explore, understand, or communicate?

* Intended Effect
What do I want the reader to experience, understand, question, or reconsider?
What should remain with them after reading?

* Material
What experiences, observations, arguments, memories, images, and research might belong in this piece?
Link to relevant Essay Development documents and other source material.

* Opening
Where might the piece begin?
What experience, image, question, observation, or provocation could draw the reader in?
What does the reader need to encounter first?

* Development
How might the piece unfold?
What ideas, experiences, arguments, or discoveries should the reader encounter?
How do these elements relate and build upon one another?

* Turns and Complications
Where might the piece's thinking change direction?
What assumptions need challenging?
Where might contradictions, alternative perspectives, or personal complications deepen the exploration?

* Conclusion
Where might the piece arrive?
What might the reader understand or see differently?
What image, realization, question, or thought could provide a meaningful ending?\n"
           :target (file+head "%<%Y%m%d%H%M%S>-${slug}.org"
                              "#+title: ${title}\n#+created: %U\n#+filetags: :construct:essay:outline:\n\n")
           :unnarrowed t)))

  (org-roam-db-autosync-mode))

(use-package org-roam-ui
  :ensure (:host github :repo "org-roam/org-roam-ui" :branch "main" :files ("*.el" "out"))
  :after org-roam
  :demand t
  :bind (("C-c n g" . org-roam-ui-open))
  :config
  (setq org-roam-ui-sync-theme t
        org-roam-ui-follow t
        org-roam-ui-update-on-save t
        org-roam-ui-open-on-start nil))


(provide 'org-roam-config)
;;; org-roam-config.el ends here
