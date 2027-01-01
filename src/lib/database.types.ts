
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "alert_prefs": {
                  Row: {
                    "cancellations": boolean,"event_day_reminder": boolean,"new_and_changed": boolean,"reminder_time": string,"results": boolean,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "cancellations"?: boolean,"event_day_reminder"?: boolean,"new_and_changed"?: boolean,"reminder_time"?: string,"results"?: boolean,"user_id": string
                  }
                  Update: {
                    "cancellations"?: boolean,"event_day_reminder"?: boolean,"new_and_changed"?: boolean,"reminder_time"?: string,"results"?: boolean,"user_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"child_alerts": {
                  Row: {
                    "child_id": string,"enabled": boolean,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "child_id": string,"enabled"?: boolean,"user_id": string
                  }
                  Update: {
                    "child_id"?: string,"enabled"?: boolean,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "child_alerts_child_id_fkey"
      columns: ["child_id"]
isOneToOne: false
      referencedRelation: "children"
      referencedColumns: ["id"]
    }
                  ]
                },"child_teams": {
                  Row: {
                    "child_id": string,"team_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "child_id": string,"team_id": string
                  }
                  Update: {
                    "child_id"?: string,"team_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "child_teams_child_id_fkey"
      columns: ["child_id"]
isOneToOne: false
      referencedRelation: "children"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "child_teams_team_id_fkey"
      columns: ["team_id"]
isOneToOne: false
      referencedRelation: "teams"
      referencedColumns: ["id"]
    }
                  ]
                },"children": {
                  Row: {
                    "color": string | null,"created_at": string,"display_name": string,"family_id": string,"grad_year": number | null,"id": string,"sort_order": number
                  }
                  ComputedFields: never
                  Insert: {
                    "color"?: string | null,"created_at"?: string,"display_name": string,"family_id": string,"grad_year"?: number | null,"id"?: string,"sort_order"?: number
                  }
                  Update: {
                    "color"?: string | null,"created_at"?: string,"display_name"?: string,"family_id"?: string,"grad_year"?: number | null,"id"?: string,"sort_order"?: number
                  }
                  Relationships: [
                    {
      foreignKeyName: "children_family_id_fkey"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    }
                  ]
                },"event_changes": {
                  Row: {
                    "change_type": Database["public"]['Enums']["event_change_type"],"changed_at": string,"event_id": string,"id": number,"old_values": Json | null
                  }
                  ComputedFields: never
                  Insert: {
                    "change_type": Database["public"]['Enums']["event_change_type"],"changed_at"?: string,"event_id": string,"id"?: never,"old_values"?: Json | null
                  }
                  Update: {
                    "change_type"?: Database["public"]['Enums']["event_change_type"],"changed_at"?: string,"event_id"?: string,"id"?: never,"old_values"?: Json | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "event_changes_event_id_fkey"
      columns: ["event_id"]
isOneToOne: false
      referencedRelation: "events"
      referencedColumns: ["id"]
    }
                  ]
                },"events": {
                  Row: {
                    "created_at": string,"created_by": string | null,"ends_at": string | null,"home_away": Database["public"]['Enums']["home_away"] | null,"id": string,"location_text": string | null,"notes": string | null,"opponent": string | null,"source": string,"source_id": string | null,"starts_at": string,"status": Database["public"]['Enums']["event_status"],"team_id": string,"time_tbd": boolean,"title": string | null,"type": Database["public"]['Enums']["event_type"],"updated_at": string,"venue_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"created_by"?: string | null,"ends_at"?: string | null,"home_away"?: Database["public"]['Enums']["home_away"] | null,"id"?: string,"location_text"?: string | null,"notes"?: string | null,"opponent"?: string | null,"source"?: string,"source_id"?: string | null,"starts_at": string,"status"?: Database["public"]['Enums']["event_status"],"team_id": string,"time_tbd"?: boolean,"title"?: string | null,"type"?: Database["public"]['Enums']["event_type"],"updated_at"?: string,"venue_id"?: string | null
                  }
                  Update: {
                    "created_at"?: string,"created_by"?: string | null,"ends_at"?: string | null,"home_away"?: Database["public"]['Enums']["home_away"] | null,"id"?: string,"location_text"?: string | null,"notes"?: string | null,"opponent"?: string | null,"source"?: string,"source_id"?: string | null,"starts_at"?: string,"status"?: Database["public"]['Enums']["event_status"],"team_id"?: string,"time_tbd"?: boolean,"title"?: string | null,"type"?: Database["public"]['Enums']["event_type"],"updated_at"?: string,"venue_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "events_team_id_fkey"
      columns: ["team_id"]
isOneToOne: false
      referencedRelation: "teams"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "events_venue_id_fkey"
      columns: ["venue_id"]
isOneToOne: false
      referencedRelation: "venues"
      referencedColumns: ["id"]
    }
                  ]
                },"families": {
                  Row: {
                    "created_at": string,"id": string,"name": string,"org_id": string,"owner_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: string,"name": string,"org_id": string,"owner_id": string
                  }
                  Update: {
                    "created_at"?: string,"id"?: string,"name"?: string,"org_id"?: string,"owner_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "families_org_id_fkey"
      columns: ["org_id"]
isOneToOne: false
      referencedRelation: "organizations"
      referencedColumns: ["id"]
    }
                  ]
                },"family_members": {
                  Row: {
                    "family_id": string,"joined_at": string,"role": Database["public"]['Enums']["family_role"],"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "family_id": string,"joined_at"?: string,"role"?: Database["public"]['Enums']["family_role"],"user_id": string
                  }
                  Update: {
                    "family_id"?: string,"joined_at"?: string,"role"?: Database["public"]['Enums']["family_role"],"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "family_members_family_id_fkey"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    }
                  ]
                },"family_preapproved_emails": {
                  Row: {
                    "added_by": string | null,"created_at": string,"email": string,"family_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "added_by"?: string | null,"created_at"?: string,"email": string,"family_id": string
                  }
                  Update: {
                    "added_by"?: string | null,"created_at"?: string,"email"?: string,"family_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "family_preapproved_emails_family_id_fkey"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    }
                  ]
                },"follows": {
                  Row: {
                    "created_at": string,"team_id": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"team_id": string,"user_id": string
                  }
                  Update: {
                    "created_at"?: string,"team_id"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "follows_team_id_fkey"
      columns: ["team_id"]
isOneToOne: false
      referencedRelation: "teams"
      referencedColumns: ["id"]
    }
                  ]
                },"invites": {
                  Row: {
                    "code": string,"created_at": string,"created_by": string | null,"expires_at": string,"family_id": string,"id": string,"revoked_at": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "code"?: string,"created_at"?: string,"created_by"?: string | null,"expires_at"?: string,"family_id": string,"id"?: string,"revoked_at"?: string | null
                  }
                  Update: {
                    "code"?: string,"created_at"?: string,"created_by"?: string | null,"expires_at"?: string,"family_id"?: string,"id"?: string,"revoked_at"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "invites_family_id_fkey"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    }
                  ]
                },"notification_outbox": {
                  Row: {
                    "created_at": string,"event_id": string | null,"id": number,"kind": string,"payload": NonNullable<Json>,"sent_at": string | null,"status": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"event_id"?: string | null,"id"?: never,"kind": string,"payload"?: NonNullable<Json>,"sent_at"?: string | null,"status"?: string,"user_id": string
                  }
                  Update: {
                    "created_at"?: string,"event_id"?: string | null,"id"?: never,"kind"?: string,"payload"?: NonNullable<Json>,"sent_at"?: string | null,"status"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "notification_outbox_event_id_fkey"
      columns: ["event_id"]
isOneToOne: false
      referencedRelation: "events"
      referencedColumns: ["id"]
    }
                  ]
                },"org_admins": {
                  Row: {
                    "created_at": string,"org_id": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"org_id": string,"user_id": string
                  }
                  Update: {
                    "created_at"?: string,"org_id"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "org_admins_org_id_fkey"
      columns: ["org_id"]
isOneToOne: false
      referencedRelation: "organizations"
      referencedColumns: ["id"]
    }
                  ]
                },"organizations": {
                  Row: {
                    "created_at": string,"id": string,"logo_url": string | null,"name": string,"primary_color": string | null,"secondary_color": string | null,"short_name": string,"slug": string,"time_zone": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: string,"logo_url"?: string | null,"name": string,"primary_color"?: string | null,"secondary_color"?: string | null,"short_name": string,"slug": string,"time_zone"?: string
                  }
                  Update: {
                    "created_at"?: string,"id"?: string,"logo_url"?: string | null,"name"?: string,"primary_color"?: string | null,"secondary_color"?: string | null,"short_name"?: string,"slug"?: string,"time_zone"?: string
                  }
                  Relationships: [
                    
                  ]
                },"profiles": {
                  Row: {
                    "created_at": string,"display_name": string | null,"id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"display_name"?: string | null,"id": string
                  }
                  Update: {
                    "created_at"?: string,"display_name"?: string | null,"id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"push_tokens": {
                  Row: {
                    "id": string,"last_seen_at": string,"platform": string,"token": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "id"?: string,"last_seen_at"?: string,"platform": string,"token": string,"user_id": string
                  }
                  Update: {
                    "id"?: string,"last_seen_at"?: string,"platform"?: string,"token"?: string,"user_id"?: string
                  }
                  Relationships: [
                    
                  ]
                },"results": {
                  Row: {
                    "event_id": string,"note": string | null,"our_score": number | null,"outcome": Database["public"]['Enums']["result_outcome"] | null,"posted_at": string,"posted_by": string | null,"their_score": number | null
                  }
                  ComputedFields: never
                  Insert: {
                    "event_id": string,"note"?: string | null,"our_score"?: number | null,"outcome"?: Database["public"]['Enums']["result_outcome"] | null,"posted_at"?: string,"posted_by"?: string | null,"their_score"?: number | null
                  }
                  Update: {
                    "event_id"?: string,"note"?: string | null,"our_score"?: number | null,"outcome"?: Database["public"]['Enums']["result_outcome"] | null,"posted_at"?: string,"posted_by"?: string | null,"their_score"?: number | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "results_event_id_fkey"
      columns: ["event_id"]
isOneToOne: true
      referencedRelation: "events"
      referencedColumns: ["id"]
    }
                  ]
                },"rsvps": {
                  Row: {
                    "event_id": string,"family_id": string,"status": Database["public"]['Enums']["rsvp_status"],"updated_at": string,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "event_id": string,"family_id": string,"status": Database["public"]['Enums']["rsvp_status"],"updated_at"?: string,"user_id": string
                  }
                  Update: {
                    "event_id"?: string,"family_id"?: string,"status"?: Database["public"]['Enums']["rsvp_status"],"updated_at"?: string,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "rsvps_event_id_fkey"
      columns: ["event_id"]
isOneToOne: false
      referencedRelation: "events"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "rsvps_family_id_fkey"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    }
                  ]
                },"seasons": {
                  Row: {
                    "created_at": string,"ends_on": string,"id": string,"name": string,"org_id": string,"starts_on": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"ends_on": string,"id"?: string,"name": string,"org_id": string,"starts_on": string
                  }
                  Update: {
                    "created_at"?: string,"ends_on"?: string,"id"?: string,"name"?: string,"org_id"?: string,"starts_on"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "seasons_org_id_fkey"
      columns: ["org_id"]
isOneToOne: false
      referencedRelation: "organizations"
      referencedColumns: ["id"]
    }
                  ]
                },"teams": {
                  Row: {
                    "category": Database["public"]['Enums']["team_category"],"created_at": string,"family_id": string | null,"gender": string | null,"id": string,"import_key": string | null,"is_active": boolean,"level": string | null,"name": string,"org_id": string,"season_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "category"?: Database["public"]['Enums']["team_category"],"created_at"?: string,"family_id"?: string | null,"gender"?: string | null,"id"?: string,"import_key"?: string | null,"is_active"?: boolean,"level"?: string | null,"name": string,"org_id": string,"season_id"?: string | null
                  }
                  Update: {
                    "category"?: Database["public"]['Enums']["team_category"],"created_at"?: string,"family_id"?: string | null,"gender"?: string | null,"id"?: string,"import_key"?: string | null,"is_active"?: boolean,"level"?: string | null,"name"?: string,"org_id"?: string,"season_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "teams_family_fk"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "teams_org_id_fkey"
      columns: ["org_id"]
isOneToOne: false
      referencedRelation: "organizations"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "teams_season_id_fkey"
      columns: ["season_id"]
isOneToOne: false
      referencedRelation: "seasons"
      referencedColumns: ["id"]
    }
                  ]
                },"venues": {
                  Row: {
                    "address": string | null,"created_at": string,"family_id": string | null,"id": string,"import_key": string | null,"latitude": number | null,"longitude": number | null,"name": string,"org_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "address"?: string | null,"created_at"?: string,"family_id"?: string | null,"id"?: string,"import_key"?: string | null,"latitude"?: number | null,"longitude"?: number | null,"name": string,"org_id": string
                  }
                  Update: {
                    "address"?: string | null,"created_at"?: string,"family_id"?: string | null,"id"?: string,"import_key"?: string | null,"latitude"?: number | null,"longitude"?: number | null,"name"?: string,"org_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "venues_family_fk"
      columns: ["family_id"]
isOneToOne: false
      referencedRelation: "families"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "venues_org_id_fkey"
      columns: ["org_id"]
isOneToOne: false
      referencedRelation: "organizations"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "accept_invite":
{ Args: { "invite_code": string }; Returns: string
                           },
"can_edit_team":
{ Args: { "target_team": string }; Returns: boolean
                           },
"can_view_team":
{ Args: { "target_team": string }; Returns: boolean
                           },
"is_family_member":
{ Args: { "target_family": string }; Returns: boolean
                           },
"is_family_owner":
{ Args: { "target_family": string }; Returns: boolean
                           },
"is_org_admin":
{ Args: { "target_org": string }; Returns: boolean
                           },
"join_preapproved_families":
{ Args: { "target_user": string,"user_email": string }; Returns: undefined
                           },
"shares_family_with":
{ Args: { "other_user": string }; Returns: boolean
                           }
          }
          Enums: {
            "event_change_type": "created"|"time"|"place"|"cancelled"|"postponed"|"details","event_status": "scheduled"|"tbd"|"completed"|"cancelled"|"postponed","event_type": "game"|"match"|"tournament"|"performance"|"production"|"other","family_role": "owner"|"member","home_away": "home"|"away"|"neutral","result_outcome": "win"|"loss"|"tie","rsvp_status": "going"|"maybe"|"not_going","team_category": "sport"|"arts"|"activity"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "event_change_type": ["created", "time", "place", "cancelled", "postponed", "details"],"event_status": ["scheduled", "tbd", "completed", "cancelled", "postponed"],"event_type": ["game", "match", "tournament", "performance", "production", "other"],"family_role": ["owner", "member"],"home_away": ["home", "away", "neutral"],"result_outcome": ["win", "loss", "tie"],"rsvp_status": ["going", "maybe", "not_going"],"team_category": ["sport", "arts", "activity"]
          }
        }
} as const
